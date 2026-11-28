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
