//
//  StreamTest.swift
//  SkipZone Comms: Phase 1 step 2, the "simulated live" test.
//  Feeds the bundled off-air RADE recording to the streaming receiver in
//  20 ms chunks (the way radio audio will arrive) and reports the results,
//  so they can be compared with the whole-file decoder.
//  Created 2026-11-24 by Claude for Sal Mancuso (W6SAL).
//
//  Structs and free functions only (no classes).
//  Python analogy: a for-loop that calls gen.send(chunk) and collects the output.
//

import Foundation
import AVFoundation

nonisolated struct StreamReport: Sendable {
    var ok = false
    var error = ""
    var chunkSamples = 160           // 160 samples at 8 kHz = 20 ms
    var pushes = 0                   // how many chunks we fed in
    var wallSeconds: Double = 0      // total processing time on this device
    var inputSeconds: Double = 0
    var outputSeconds: Double = 0
    var symbols: Int32 = 0
    var syncSymbols: Int32 = 0
    var validFrames: Int32 = 0
    var eooCount: Int32 = 0
    var eooBits: Int32 = 0           // size of the saved End of Over bit block
    var meanSnrDb: Float = 0
    var droppedSamples = 0           // should always be 0
    var outputPath = ""
    var callsigns: [String] = []     // ADDED 2026-11-25 (feature C2): decoded from End of Over frames

    var speedFactor: Double { wallSeconds > 0 ? inputSeconds / wallSeconds : 0 }
    var syncPercent: Double { symbols > 0 ? 100.0 * Double(syncSymbols) / Double(symbols) : 0 }
    var msPerChunk: Double { pushes > 0 ? 1000.0 * wallSeconds / Double(pushes) : 0 }
}

// Blocking: call from a background task, never the main thread.
// CHANGED 2026-11-27 (TX-0): optional `fileURL` and `outName` so the TX loopback test can stream
// its own encoded file. Defaults keep the original behavior (bundled offair_8k.wav).
nonisolated func streamBundledTestWav(chunk: Int = 160, fileURL: URL? = nil,
                                      outName: String = "streamed_offair_16k.wav") -> StreamReport {
    var report = StreamReport()
    report.chunkSamples = chunk

    // 1. Read the clip as floats, exactly how AVAudioEngine will hand us radio audio.
    guard let url = fileURL ?? Bundle.main.url(forResource: "offair_8k", withExtension: "wav") else {
        report.error = "offair_8k.wav is missing from the app bundle"
        return report
    }
    let file: AVAudioFile
    do { file = try AVAudioFile(forReading: url) } catch {
        report.error = "Couldn't open the WAV: \(error.localizedDescription)"
        return report
    }
    let format = file.processingFormat
    guard format.sampleRate == 8000, format.channelCount == 1 else {
        report.error = "Expected 8000 Hz mono, got \(format.sampleRate) Hz, \(format.channelCount) ch"
        return report
    }
    guard let buffer = AVAudioPCMBuffer(pcmFormat: format,
                                        frameCapacity: AVAudioFrameCount(file.length)) else {
        report.error = "Couldn't allocate the audio buffer"
        return report
    }
    do { try file.read(into: buffer) } catch {
        report.error = "Couldn't read the WAV: \(error.localizedDescription)"
        return report
    }
    guard let channel = buffer.floatChannelData?[0] else {
        report.error = "WAV has no float samples"
        return report
    }
    let n = Int(buffer.frameLength)
    let samples = Array(UnsafeBufferPointer(start: channel, count: n))
    report.inputSeconds = Double(n) / 8000.0

    // 2. Open the streaming receiver (RADE V1).
    guard let rx = szc_rx_open(0) else {
        report.error = "szc_rx_open failed"
        return report
    }
    defer { szc_rx_close(rx) }

    let cap = Int(szc_rx_speech_cap(rx, Int32(chunk)))
    var speechChunk = [Float](repeating: 0, count: max(cap, 1))
    var speech: [Float] = []
    speech.reserveCapacity(n * 2)
    var status = szc_rx_status()

    // 3. Feed it 20 ms at a time.
    let start = Date()
    var i = 0
    while i < n {
        let take = min(chunk, n - i)
        let got: Int32 = samples.withUnsafeBufferPointer { inPtr in
            speechChunk.withUnsafeMutableBufferPointer { outPtr in
                szc_rx_push(rx, inPtr.baseAddress! + i, Int32(take),
                            outPtr.baseAddress, Int32(cap), &status)
            }
        }
        if got < 0 {
            report.error = "szc_rx_push rejected its arguments"
            return report
        }
        if got > 0 {
            speech.append(contentsOf: speechChunk[0..<Int(got)])
        }
        report.droppedSamples += Int(status.dropped_samples)
        report.pushes += 1
        // ADDED 2026-11-25 (feature C2): decode the callsign at each End of Over
        if status.eoo != 0 {
            report.callsigns.append(decodeLastCallsign(rx) ?? "(didn't decode)")
        }
        i += take
    }
    report.wallSeconds = Date().timeIntervalSince(start)

    // 4. Totals from the last status snapshot.
    report.symbols     = status.total_symbols
    report.syncSymbols = status.total_sync_symbols
    report.validFrames = status.total_valid_frames
    report.eooCount    = status.total_eoo
    report.meanSnrDb   = status.mean_snr_db
    report.eooBits     = szc_rx_last_eoo_bits(rx, nil, 0)

    // 5. Save the speech so it can be played and compared.
    let outURL = FileManager.default.temporaryDirectory
        .appendingPathComponent(outName)   // CHANGED 2026-11-27 (TX-0): was "streamed_offair_16k.wav"
    let writeResult: Int32 = speech.withUnsafeBufferPointer { ptr in
        szc_write_speech_wav(outURL.path, ptr.baseAddress, Int32(ptr.count), 16000)
    }
    guard writeResult == 0 else {
        report.error = "Couldn't write the speech WAV"
        return report
    }
    report.outputSeconds = Double(speech.count) / 16000.0
    report.outputPath = outURL.path
    report.ok = true
    return report
}
