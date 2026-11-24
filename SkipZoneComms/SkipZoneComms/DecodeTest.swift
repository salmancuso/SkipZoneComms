//
//  DecodeTest.swift
//  SkipZone Comms: Phase 0 exit test. Decode the bundled off-air RADE recording
//  (offair_8k.wav) on the iPhone and report how fast it ran.
//  Created 2026-11-24 by Claude for Sal Mancuso (W6SAL).
//
//  Structs and free functions only (no classes).
//  Python analogy: DecodeReport is a frozen dataclass; decodeBundledTestWav()
//  is a plain def that calls the C library (like ctypes) and returns the dataclass.
//

import Foundation
import AVFoundation

// What one decode run produced. "nonisolated" + Sendable means it can be built on a
// background thread and handed to the screen safely (the project defaults to main-thread code).
nonisolated struct DecodeReport: Sendable {
    var code: Int32 = -99            // SZC_OK (0) or an SZC_ERR_* code
    var wallSeconds: Double = 0      // how long the decode took on this device
    var inputSeconds: Double = 0     // length of the RADE recording
    var outputSeconds: Double = 0    // length of the decoded speech
    var symbols: Int32 = 0
    var syncSymbols: Int32 = 0
    var validFrames: Int32 = 0
    var eooCount: Int32 = 0
    var snrDb: Float = 0
    var outputPath: String = ""

    var ok: Bool { code == 0 }

    // 20.0 means a 60 s recording decoded in 3 s. Above 1.0 = faster than real time.
    var speedFactor: Double { wallSeconds > 0 ? inputSeconds / wallSeconds : 0 }

    var syncPercent: Double { symbols > 0 ? 100.0 * Double(syncSymbols) / Double(symbols) : 0 }
}

// Plain-English text for the C error codes (values match szc_rade_decode_file.h).
nonisolated func decodeErrorText(_ code: Int32) -> String {
    switch code {
    case 0:  return "OK"
    case -1: return "Couldn't open the input WAV"
    case -2: return "Input isn't a WAV file"
    case -3: return "Input must be 8000 Hz, 16-bit, mono"
    case -4: return "Out of memory"
    case -5: return "RADE receiver failed to open"
    case -6: return "Couldn't write the output WAV"
    case -98: return "offair_8k.wav is missing from the app bundle"
    default: return "Unknown error \(code)"
    }
}

// Blocking: runs the whole decode. Call it from a background task, never the main thread.
nonisolated func decodeBundledTestWav() -> DecodeReport {
    var report = DecodeReport()

    guard let inURL = Bundle.main.url(forResource: "offair_8k", withExtension: "wav") else {
        report.code = -98
        return report
    }
    let outURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("decoded_offair_16k.wav")

    var result = szc_decode_result()          // C struct, starts zeroed
    let start = Date()
    let code = szc_rade_decode_wav(inURL.path, outURL.path, 0, &result)   // 0 = RADE V1
    report.wallSeconds = Date().timeIntervalSince(start)

    report.code = code
    report.inputSeconds = result.input_seconds
    report.outputSeconds = result.output_seconds
    report.symbols = result.symbols
    report.syncSymbols = result.sync_symbols
    report.validFrames = result.valid_frames
    report.eooCount = result.eoo_count
    report.snrDb = result.snr_db_mean
    report.outputPath = outURL.path
    return report
}

// Safety check before playing speech. A radio (QMX, Digirig) shows up as a wired
// headset, so playing to it would put speech into the radio and could key VOX.
// Returns (ok, name of the current output).
func speechOutputCheck() -> (ok: Bool, name: String) {
    let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
    let name = outputs.map { $0.portName }.joined(separator: ", ")
    let risky: Set<AVAudioSession.Port> = [.headphones, .usbAudio, .lineOut]
    let ok = !outputs.contains { risky.contains($0.portType) }
    return (ok, name.isEmpty ? "none" : name)
}
