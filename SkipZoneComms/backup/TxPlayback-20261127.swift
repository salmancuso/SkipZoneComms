//
//  TxPlayback.swift
//  SkipZone Comms: Phase 2 step TX-1, play a pre-made RADE file into the radio (Diagnostics).
//  Created 2026-11-27 by Claude for Sal Mancuso (W6SAL).
//
//  Proves the TRANSMIT audio route without a mic: the RADE file from the TX-0 test goes out
//  over USB to the radio (QMX in SSB/USB mode, Menu > SSB > Input = USB, VOX on, DUMMY LOAD).
//  The FT-891 + FreeDV on the Mac is the receiver.
//
//  Route: AVAudioSession .multiRoute with the iPhone mic as preferred input, the same setup that
//  worked in Phase 0 (TX3) and that live transmit will use.
//  Safety: refuses to play unless every output is radio-like (.usbAudio / .headphones / .lineOut;
//  radios show up as a wired headset). With no radio, .multiRoute would fall back to the speaker.
//  Level: the file peaks at -6 dBFS (rade_c headroom). TX level adds gain (capped at +5 dB) and
//  samples are clamped to ±1.0, so it can't wrap. Mono is copied to both channels (stereo TX,
//  JS8 lesson); the engine's mixer converts 8 kHz to the hardware rate.
//  Structs + free functions; Apple's engine/player objects are only held.
//

import Foundation
import AVFAudio
import AVFoundation

/// Everything needed to stop a file transmission.
struct TxFilePlayer {
    let engine: AVAudioEngine
    let player: AVAudioPlayerNode
    let seconds: Double
    let outputName: String
}

let txTestMaxLevelDb: Float = 5     // 5 dB over the file's -6 dBFS peak = -1 dBFS

/// Blocking: switch to the transmit route. Runs on audioSessionQueue (D8 rule).
nonisolated func configureTxSessionBlocking() -> (ok: Bool, message: String, outputName: String) {
    let s = AVAudioSession.sharedInstance()
    try? s.setActive(false, options: .notifyOthersOnDeactivation)
    do {
        try s.setCategory(.multiRoute, mode: .default, options: [])
        try s.setPreferredSampleRate(48_000)
        try s.setActive(true)
    } catch {
        return (false, "Audio session error: \(error.localizedDescription)", "")
    }
    if let mic = s.availableInputs?.first(where: { $0.portType == .builtInMic }) {
        try? s.setPreferredInput(mic)          // Phase 0 TX3: mic in, radio out
    }
    let outputs = s.currentRoute.outputs
    let names = outputs.map(\.portName).joined(separator: "+")
    let radioLike: Set<AVAudioSession.Port> = [.usbAudio, .headphones, .lineOut]
    guard !outputs.isEmpty, outputs.allSatisfy({ radioLike.contains($0.portType) }) else {
        return (false, "Not transmitting: the output is \(names.isEmpty ? "nothing" : names), not the radio. Plug the radio into USB-C and try again.", "")
    }
    return (true, "", names)
}

/// Reads the 8 kHz mono RADE file, applies the TX level, and makes a stereo buffer.
func loadRadeFileForTx(url: URL, levelDb: Float) -> (buffer: AVAudioPCMBuffer?, peakDbfs: Float, seconds: Double, error: String) {
    guard let file = try? AVAudioFile(forReading: url) else {
        return (nil, -120, 0, "Couldn't open the RADE file. Run the TX encoder test first.")
    }
    let inFmt = file.processingFormat
    guard inFmt.channelCount == 1,
          let mono = AVAudioPCMBuffer(pcmFormat: inFmt, frameCapacity: AVAudioFrameCount(file.length)),
          (try? file.read(into: mono)) != nil,
          let src = mono.floatChannelData?[0],
          let stereoFmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: inFmt.sampleRate,
                                        channels: 2, interleaved: false),
          let stereo = AVAudioPCMBuffer(pcmFormat: stereoFmt, frameCapacity: mono.frameLength),
          let left = stereo.floatChannelData?[0],
          let right = stereo.floatChannelData?[1] else {
        return (nil, -120, 0, "Couldn't read the RADE file (expected 8 kHz mono).")
    }
    let n = Int(mono.frameLength)
    stereo.frameLength = mono.frameLength
    let gain = powf(10, min(levelDb, txTestMaxLevelDb) / 20)
    var peak: Float = 0
    for i in 0..<n {
        let v = max(-1, min(1, src[i] * gain))
        left[i] = v
        right[i] = v
        peak = max(peak, abs(v))
    }
    let peakDb = peak > 0 ? 20 * log10f(peak) : -120
    return (stereo, peakDb, Double(n) / inFmt.sampleRate, "")
}

/// Switches to the TX route and starts playing. Receive must already be stopped (Diagnostics does that).
func startTxFilePlayback(url: URL, levelDb: Float) async -> (tx: TxFilePlayer?, message: String) {
    let session = await onAudioSessionQueue { configureTxSessionBlocking() }
    guard session.ok else {
        audioSessionQueue.async { prepareSessionForPickerBlocking() }   // back to the RX-friendly session
        return (nil, session.message)
    }
    let loaded = loadRadeFileForTx(url: url, levelDb: levelDb)
    guard let buffer = loaded.buffer else {
        audioSessionQueue.async { prepareSessionForPickerBlocking() }
        return (nil, loaded.error)
    }

    let engine = AVAudioEngine()
    let player = AVAudioPlayerNode()
    engine.attach(player)
    engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
    engine.prepare()
    do {
        try engine.start()
    } catch {
        audioSessionQueue.async { prepareSessionForPickerBlocking() }
        return (nil, "Audio engine didn't start: \(error.localizedDescription)")
    }
    player.scheduleBuffer(buffer, completionHandler: nil)
    player.play()
    let tx = TxFilePlayer(engine: engine, player: player, seconds: loaded.seconds, outputName: session.outputName)
    return (tx, String(format: "Transmitting %.1f s of RADE to %@, peak %.1f dBFS.",
                       loaded.seconds, session.outputName, loaded.peakDbfs))
}

/// Stops sending and puts the session back for receive.
func stopTxFilePlayback(_ tx: TxFilePlayer) {
    tx.player.stop()
    tx.engine.stop()
    audioSessionQueue.async { prepareSessionForPickerBlocking() }
}
