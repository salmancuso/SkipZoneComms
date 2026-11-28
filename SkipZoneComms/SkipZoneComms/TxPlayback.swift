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
import UIKit   // ADDED 2026-11-27 (TX-1 fix): keep the screen awake while transmitting

/// Everything needed to stop a file transmission (or the test tone).
/// CHANGED 2026-11-27 (TX-1 fix): player is optional; the test tone uses a source node instead.
struct TxFilePlayer {
    let engine: AVAudioEngine
    let player: AVAudioPlayerNode?
    let seconds: Double
    let outputName: String
}

// MARK: - TX-1 fix (ADDED 2026-11-27)
// 1. Screen lock: iOS suspends the app when the screen locks, which stops the audio mid-over.
//    Keep the screen awake while transmitting.
// 2. Match what works in SkipJS8 ("TX stereo at hardware rate"): resample the 8 kHz RADE audio
//    to the hardware rate (usually 48 kHz) ourselves, instead of handing the mixer 8 kHz.
// 3. A 1 kHz test tone (same generator as the Phase 0 Route Probe, amplitude 0.9) through the
//    exact same route, to prove keying separately from RADE.

/// Hardware output rate for the current route (48 kHz on the QMX).
func txHardwareRate(_ engine: AVAudioEngine) -> Double {
    let r = engine.outputNode.outputFormat(forBus: 0).sampleRate
    return r > 0 ? r : 48_000
}

/// Stereo float buffer → same audio at `rate` (stereo). Runs the converter on the calling thread.
nonisolated func resampleStereo(_ input: AVAudioPCMBuffer, to rate: Double) -> AVAudioPCMBuffer? {
    if input.format.sampleRate == rate { return input }
    guard let outFmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: rate,
                                     channels: 2, interleaved: false),
          let converter = AVAudioConverter(from: input.format, to: outFmt) else { return nil }
    let ratio = rate / input.format.sampleRate
    let capacity = AVAudioFrameCount(Double(input.frameLength) * ratio) + 4096
    guard let output = AVAudioPCMBuffer(pcmFormat: outFmt, frameCapacity: capacity) else { return nil }
    var fed = false
    var error: NSError?
    let status = converter.convert(to: output, error: &error) { _, inStatus in
        if fed {
            inStatus.pointee = .endOfStream
            return nil
        }
        fed = true
        inStatus.pointee = .haveData
        return input
    }
    return (status == .error || output.frameLength == 0) ? nil : output
}

/// 1 kHz sine on every channel; phase from the sample timestamp (no captured state).
nonisolated func makeTxToneBlock(sampleRate: Double, amplitude: Float) -> AVAudioSourceNodeRenderBlock {
    let step = 2 * Double.pi * 1000 / sampleRate
    return { _, timestamp, frameCount, audioBufferList in
        let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
        let t0 = timestamp.pointee.mSampleTime
        for buffer in buffers {
            guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
            for f in 0..<Int(frameCount) {
                data[f] = Float(sin(step * (t0 + Double(f)))) * amplitude
            }
        }
        return noErr
    }
}

/// Sends a steady 1 kHz tone through the TX route (proves the QMX keys on our audio at all).
func startTxTestTone(seconds: Double, amplitude: Float = 0.9) async -> (tx: TxFilePlayer?, message: String) {
    let session = await onAudioSessionQueue { configureTxSessionBlocking() }
    guard session.ok else {
        audioSessionQueue.async { prepareSessionForPickerBlocking() }
        return (nil, session.message)
    }
    let engine = AVAudioEngine()
    let rate = txHardwareRate(engine)
    guard let fmt = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 2) else {
        audioSessionQueue.async { prepareSessionForPickerBlocking() }
        return (nil, "Couldn't make the tone format.")
    }
    let src = AVAudioSourceNode(format: fmt, renderBlock: makeTxToneBlock(sampleRate: rate, amplitude: amplitude))
    engine.attach(src)
    engine.connect(src, to: engine.mainMixerNode, format: fmt)
    engine.prepare()
    do {
        try engine.start()
    } catch {
        audioSessionQueue.async { prepareSessionForPickerBlocking() }
        return (nil, "Audio engine didn't start: \(error.localizedDescription)")
    }
    UIApplication.shared.isIdleTimerDisabled = true
    let vol = AVAudioSession.sharedInstance().outputVolume
    return (TxFilePlayer(engine: engine, player: nil, seconds: seconds, outputName: session.outputName),
            String(format: "Test tone: 1 kHz at %.1f dBFS, %.0f Hz stereo, to %@. iPhone volume %.0f%%.",
                   20 * log10f(amplitude), rate, session.outputName, vol * 100))
}

// CHANGED 2026-11-27 (TX audio level, Sal): was 5. RADE leaves the encoder at half scale (-6 dBFS);
// QRP Labs says the QMX expects USB audio at FULL amplitude (like SkipJS8's TX level ~90).
//   0 dB = RADE as encoded, +6 dB = full scale, up to +10 dB = gentle limiting for radios that need it hot.
let txTestMaxLevelDb: Float = 10
let txMinLevelDb: Float = -12
let kTxLevelDb = "txLevelDb"        // shared setting: Station > Transmit, TX-1 test, and live TX later

/// Soft limiter: straight through up to 0.8, then eases toward 1.0 instead of hard clipping.
/// Python analogy: np.where(|x|<=0.8, x, sign(x)*(0.8 + 0.2*tanh((|x|-0.8)/0.2))).
nonisolated func txSoftLimit(_ x: Float) -> Float {
    let a = abs(x)
    guard a > 0.8 else { return x }
    let y = 0.8 + 0.2 * tanhf((a - 0.8) / 0.2)
    return x < 0 ? -y : y
}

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
        // let v = max(-1, min(1, src[i] * gain))   // before 2026-11-27 TX level change (hard clamp)
        let v = txSoftLimit(src[i] * gain)          // CHANGED: soft limit, never past ±1.0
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
    // CHANGED 2026-11-27 (TX-1 fix): resample to the hardware rate first (SkipJS8 lesson);
    // was: engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
    let rate = txHardwareRate(engine)
    guard let hwBuffer = resampleStereo(buffer, to: rate) else {
        audioSessionQueue.async { prepareSessionForPickerBlocking() }
        return (nil, "Couldn't convert the RADE audio to \(Int(rate)) Hz.")
    }
    engine.connect(player, to: engine.mainMixerNode, format: hwBuffer.format)
    engine.prepare()
    do {
        try engine.start()
    } catch {
        audioSessionQueue.async { prepareSessionForPickerBlocking() }
        return (nil, "Audio engine didn't start: \(error.localizedDescription)")
    }
    player.scheduleBuffer(hwBuffer, completionHandler: nil)
    player.play()
    UIApplication.shared.isIdleTimerDisabled = true   // ADDED (TX-1 fix): don't let the screen lock mid-over
    let vol = AVAudioSession.sharedInstance().outputVolume
    let tx = TxFilePlayer(engine: engine, player: player, seconds: loaded.seconds, outputName: session.outputName)
    return (tx, String(format: "Transmitting %.1f s of RADE to %@ at %.0f Hz, peak %.1f dBFS. iPhone volume %.0f%%.",
                       loaded.seconds, session.outputName, rate, loaded.peakDbfs, vol * 100))
}

/// Stops sending and puts the session back for receive.
func stopTxFilePlayback(_ tx: TxFilePlayer) {
    tx.player?.stop()      // CHANGED (TX-1 fix): optional (nil for the test tone)
    tx.engine.stop()
    audioSessionQueue.async { prepareSessionForPickerBlocking() }
}
