//
//  TxTest.swift
//  SkipZone Comms: Phase 2 step TX-0, the transmit encoder loopback test (Diagnostics).
//  Created 2026-11-27 by Claude for Sal Mancuso (W6SAL).
//
//  1. Decode the bundled off-air clip to speech (existing decoder) → decoded_offair_16k.wav
//  2. ENCODE that speech to RADE V1 with our callsign in the End of Over → tx_test_rade_8k.wav
//  3. Stream-decode our own RADE file (existing receiver) → sync, SNR, callsign, speech
//  If step 3 reads back clear speech and our callsign, the iPhone transmit encoder works.
//  The RADE file can also be shared to the Mac and decoded by FreeDV as an independent check.
//  Free functions + a plain struct. Python analogy: a small test script with three calls.
//

import Foundation
import AVFAudio   // ADDED 2026-11-27 (TX-2a): AVAudioFile to read the speech as floats

nonisolated struct TxTestReport: Sendable {
    var ok = false
    var error = ""
    var speechInSeconds = 0.0
    var modemSeconds = 0.0
    var modemFrames = 0
    var callsignSent = false
    var encodeWallSeconds = 0.0
    var modemPath = ""            // tx_test_rade_8k.wav (share to the Mac / FreeDV)
    var loopback = StreamReport() // our receiver reading our own transmission
    var encodeSpeed: Double { encodeWallSeconds > 0 ? speechInSeconds / encodeWallSeconds : 0 }
}

/// Blocking: call from a background task. Live receive must be stopped (Diagnostics does that).
nonisolated func runTxLoopbackTest(callsign: String) -> TxTestReport {
    var report = TxTestReport()

    // 1. Speech to encode: decode the bundled off-air clip first.
    let decoded = decodeBundledTestWav()
    guard decoded.ok else {
        report.error = "Step 1 (decode the test clip) failed: \(decodeErrorText(decoded.code))"
        return report
    }

    // 2. Encode it to RADE V1 with our callsign.
    let modemURL = FileManager.default.temporaryDirectory.appendingPathComponent("tx_test_rade_8k.wav")
    var enc = szc_encode_result()
    let start = Date()
    let code = szc_rade_encode_wav(decoded.outputPath, modemURL.path, callsign, &enc)
    report.encodeWallSeconds = Date().timeIntervalSince(start)
    guard code == 0 else {
        report.error = "Step 2 (encode) failed: \(code == -7 ? "feature extractor didn't start" : decodeErrorText(code))"
        return report
    }
    report.speechInSeconds = enc.input_seconds
    report.modemSeconds = enc.output_seconds
    report.modemFrames = Int(enc.modem_frames)
    report.callsignSent = enc.callsign_sent != 0
    report.modemPath = modemURL.path

    // 3. Read our own transmission back with the live receiver code.
    let back = streamBundledTestWav(chunk: 160, fileURL: modemURL, outName: "tx_loopback_16k.wav")
    report.loopback = back
    guard back.ok else {
        report.error = "Step 3 (decode our own RADE) failed: \(back.error)"
        return report
    }
    report.ok = true
    return report
}

// MARK: - TX-2a (ADDED 2026-11-27): streaming encoder test
//
// Same idea as the loopback above, but the speech goes through the STREAMING transmitter
// (szc_tx) in odd-sized chunks, like live mic audio will (1365 samples ≈ one 4096-frame
// 48 kHz mic buffer after resampling to 16 kHz). Then 1 s of silence (the tail), then our
// receiver reads it back. Pass = sync, speech, and our callsign, same as the file encoder.

nonisolated func runTxStreamTest(callsign: String, chunk: Int = 1365) -> TxTestReport {
    var report = TxTestReport()

    // 1. Speech: decode the bundled clip, then read the 16 kHz speech back as floats.
    let decoded = decodeBundledTestWav()
    guard decoded.ok else {
        report.error = "Step 1 (decode the test clip) failed: \(decodeErrorText(decoded.code))"
        return report
    }
    guard let file = try? AVAudioFile(forReading: URL(fileURLWithPath: decoded.outputPath)),
          file.processingFormat.sampleRate == 16000, file.processingFormat.channelCount == 1,
          let buf = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
          (try? file.read(into: buf)) != nil,
          let ch = buf.floatChannelData?[0] else {
        report.error = "Step 1 (read the speech as 16 kHz floats) failed"
        return report
    }
    let speech = Array(UnsafeBufferPointer(start: ch, count: Int(buf.frameLength)))
    report.speechInSeconds = Double(speech.count) / 16000

    // 2. Stream it through the transmitter in chunks.
    guard let tx = szc_tx_open(callsign) else {
        report.error = "Step 2 (szc_tx_open) failed"
        return report
    }
    var modem: [Float] = []
    modem.reserveCapacity(speech.count / 2 + 16000)
    let start = Date()
    var i = 0
    while i < speech.count {
        let take = min(chunk, speech.count - i)
        let cap = Int(szc_tx_modem_cap(tx, Int32(take)))
        var out = [Float](repeating: 0, count: max(cap, 1))
        let got: Int32 = speech.withUnsafeBufferPointer { inPtr in
            out.withUnsafeMutableBufferPointer { outPtr in
                szc_tx_push(tx, inPtr.baseAddress! + i, Int32(take), outPtr.baseAddress, Int32(cap))
            }
        }
        if got < 0 {
            szc_tx_close(tx)
            report.error = "Step 2 (szc_tx_push) rejected its arguments"
            return report
        }
        modem.append(contentsOf: out[0..<Int(got)])
        i += take
    }
    let endCap = Int(szc_tx_end_cap(tx))
    var endOut = [Float](repeating: 0, count: max(endCap, 1))
    let endGot = endOut.withUnsafeMutableBufferPointer { szc_tx_end(tx, $0.baseAddress, Int32(endCap)) }
    if endGot > 0 { modem.append(contentsOf: endOut[0..<Int(endGot)]) }
    report.encodeWallSeconds = Date().timeIntervalSince(start)
    report.modemFrames = Int(szc_tx_modem_frames(tx))
    report.callsignSent = szc_tx_callsign_set(tx) != 0
    szc_tx_close(tx)
    modem.append(contentsOf: [Float](repeating: 0, count: 8000))   // the 1 s tail before unkey
    report.modemSeconds = Double(modem.count) / 8000

    // 3. Save it and read it back with our receiver.
    let modemURL = FileManager.default.temporaryDirectory.appendingPathComponent("tx_stream_rade_8k.wav")
    let w = modem.withUnsafeBufferPointer { szc_write_speech_wav(modemURL.path, $0.baseAddress, Int32($0.count), 8000) }
    guard w == 0 else {
        report.error = "Step 3 (write the RADE WAV) failed"
        return report
    }
    report.modemPath = modemURL.path
    let back = streamBundledTestWav(chunk: 160, fileURL: modemURL, outName: "tx_stream_loopback_16k.wav")
    report.loopback = back
    guard back.ok else {
        report.error = "Step 3 (decode our own RADE) failed: \(back.error)"
        return report
    }
    report.ok = true
    return report
}
