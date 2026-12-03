//
//  LiveTx.swift
//  SkipZone Comms: live transmit, hold PTT and talk (Phase 2, step TX-2b).
//  Created 2026-11-27 by Claude for Sal Mancuso (W6SAL).
//
//  PTT down (LiveRxView handles receive stop/restart):
//    TX route (.multiRoute, iPhone mic in, radio out; refuses unless the output is the radio)
//    → mic tap (hardware rate) → 16 kHz → szc_tx (streaming RADE V1) → 8 kHz modem
//    → TX audio level + soft limit → hardware rate → stereo → player → radio (VOX keys it)
//  PTT up:
//    stop the mic → szc_tx_end (last partial frame + End of Over with our callsign)
//    → 1 s of silence (receivers need it to catch the EOO; also rides the radio's VOX hang)
//    → wait until it has all played → stop.
//  Same proven pieces as TX-0/1/2a: the TX route (TxPlayback.swift), the streaming encoder,
//  the level/limiter, and the converter pattern from LiveRx (pointer flag, .noDataNow keeps
//  filter state between chunks). Output is primed with 0.3 s before playing so the radio gets
//  a steady stream (gaps would drop VOX and break RADE sync).
//  Structs + free functions; Apple's engine/player/converter objects are only held.
//

import Foundation
import AVFAudio
import AVFoundation
import UIKit
import Synchronization

/// Everything needed to finish an over.
struct LiveTx {
    let engine: AVAudioEngine
    let player: AVAudioPlayerNode
    let tx: OpaquePointer               // szc_tx*
    let convOut: AVAudioConverter       // 8 kHz → hardware rate (mono)
    let outFormat: AVAudioFormat        // hardware rate, stereo
    let outputName: String
}

nonisolated let txQueue = DispatchQueue(label: "com.salvatorepuccimancuso.SkipZoneComms.tx", qos: .userInteractive)
nonisolated let txScheduledSamples = Atomic<Int>(0)     // samples handed to the player, not yet played
nonisolated let txPending = Mutex<[Float]>([])          // hardware-rate samples waiting for priming
nonisolated let txPrimed = Atomic<Bool>(false)
nonisolated let txGainLinear = Mutex<Float>(1)
let txTimeoutSeconds: Double = 120                      // Sal, 2026-11-27: 2-minute default

// MARK: - Start / stop

func startLiveTx(callsign: String, levelDb: Float) async -> (tx: LiveTx?, message: String) {
    let session = await onAudioSessionQueue { configureTxSessionBlocking() }
    guard session.ok else {
        await onAudioSessionQueue { prepareSessionForPickerBlocking() }
        return (nil, session.message)
    }
    guard let tx = szc_tx_open(callsign) else {
        await onAudioSessionQueue { prepareSessionForPickerBlocking() }
        return (nil, "RADE transmitter failed to open.")
    }

    let engine = AVAudioEngine()
    let input = engine.inputNode
    let inFmt = input.outputFormat(forBus: 0)
    let hw = txHardwareRate(engine)
    guard inFmt.channelCount > 0, inFmt.sampleRate > 0,
          let monoIn = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: inFmt.sampleRate, channels: 1, interleaved: false),
          let fmt16 = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false),
          let fmt8 = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 8000, channels: 1, interleaved: false),
          let monoOut = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: hw, channels: 1, interleaved: false),
          let stereoOut = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: hw, channels: 2, interleaved: false),
          let conv16 = AVAudioConverter(from: monoIn, to: fmt16),
          let convOut = AVAudioConverter(from: fmt8, to: monoOut) else {
        szc_tx_close(tx)
        await onAudioSessionQueue { prepareSessionForPickerBlocking() }
        return (nil, "No microphone input, or the audio formats couldn't be set up.")
    }

    // ADDED 2026-11-29: fresh mic processing state for each over (AGC on unless turned off in Station)
    resetMicProc(agcOn: UserDefaults.standard.object(forKey: kMicAgcOn) as? Bool ?? true,
                 presenceOn: UserDefaults.standard.object(forKey: kMicPresenceOn) as? Bool ?? false)   // CHANGED 2026-11-29: default OFF (Sal: EQ'd voice "sounds nothing like me")
    txScheduledSamples.store(0, ordering: .relaxed)
    txPending.withLock { $0.removeAll() }
    txPrimed.store(false, ordering: .relaxed)
    txGainLinear.withLock { $0 = powf(10, min(levelDb, txTestMaxLevelDb) / 20) }

    let player = AVAudioPlayerNode()
    engine.attach(player)
    engine.connect(player, to: engine.mainMixerNode, format: stereoOut)
    input.installTap(onBus: 0, bufferSize: 4096, format: inFmt,
                     block: makeTxTapBlock(conv16: conv16, convOut: convOut, tx: tx,
                                           player: player, outFormat: stereoOut))
    engine.prepare()
    do {
        try engine.start()
    } catch {
        input.removeTap(onBus: 0)
        szc_tx_close(tx)
        await onAudioSessionQueue { prepareSessionForPickerBlocking() }
        return (nil, "Audio engine didn't start: \(error.localizedDescription)")
    }
    player.play()
    UIApplication.shared.isIdleTimerDisabled = true
    let live = LiveTx(engine: engine, player: player, tx: tx, convOut: convOut,
                      outFormat: stereoOut, outputName: session.outputName)
    // return (live, "Transmitting to \(session.outputName). Talk now; release to send your callsign.")
    // CHANGED 2026-12-03 (Sal): neutral wording that fits both hold and tap mode
    return (live, "Transmitting to \(session.outputName). Talk now; your callsign goes out when you stop.")
}

/// End of over: callsign + 1 s tail, wait for it to play out, then shut down.
/// The caller restores the receive session afterwards.
func endLiveTx(_ t: LiveTx) async {
    t.engine.inputNode.removeTap(onBus: 0)          // no more mic audio
    let tx = t.tx, convOut = t.convOut, player = t.player, fmt = t.outFormat
    await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
        txQueue.async {                             // after any mic chunks still queued
            let cap = Int(szc_tx_end_cap(tx))
            var out = [Float](repeating: 0, count: max(cap, 1))
            let got = out.withUnsafeMutableBufferPointer { szc_tx_end(tx, $0.baseAddress, Int32(cap)) }
            var tail: [Float] = got > 0 ? Array(out[0..<Int(got)]) : []
            tail.append(contentsOf: [Float](repeating: 0, count: 8000))   // 1 s of silence
            sendTxModem(tail, force: true, convOut: convOut, player: player, outFormat: fmt)
            cont.resume()
        }
    }
    let deadline = Date().addingTimeInterval(6)
    while txScheduledSamples.load(ordering: .relaxed) > 0 && Date() < deadline {
        try? await Task.sleep(for: .milliseconds(50))
    }
    t.player.stop()
    t.engine.stop()
    txQueue.sync { szc_tx_close(tx) }
}

// MARK: - Audio thread → TX queue

nonisolated func makeTxTapBlock(conv16: AVAudioConverter, convOut: AVAudioConverter, tx: OpaquePointer,
                                player: AVAudioPlayerNode, outFormat: AVAudioFormat) -> AVAudioNodeTapBlock {
    return { buffer, _ in
        guard let ch0 = buffer.floatChannelData?[0] else { return }
        let n = Int(buffer.frameLength)
        guard n > 0 else { return }
        let samples = Array(UnsafeBufferPointer(start: ch0, count: n))   // copy, then off the audio thread
        txQueue.async {
            processTxChunk(samples, conv16: conv16, convOut: convOut, tx: tx, player: player, outFormat: outFormat)
        }
    }
}

/// Runs on txQueue: mic (hardware rate) → 16 kHz → RADE → radio.
nonisolated func processTxChunk(_ samples: [Float], conv16: AVAudioConverter, convOut: AVAudioConverter,
                                tx: OpaquePointer, player: AVAudioPlayerNode, outFormat: AVAudioFormat) {
    // let speech = convertTxChunk(samples, converter: conv16)   // before 2026-11-29 (raw mic)
    // CHANGED 2026-11-29 (Sal): low-cut + AGC + limiter before the encoder (decoded audio was clipping)
    let speech = processMic(convertTxChunk(samples, converter: conv16))
    guard !speech.isEmpty else { return }
    let cap = Int(szc_tx_modem_cap(tx, Int32(speech.count)))
    var modem = [Float](repeating: 0, count: max(cap, 1))
    let got: Int32 = speech.withUnsafeBufferPointer { inPtr in
        modem.withUnsafeMutableBufferPointer { outPtr in
            szc_tx_push(tx, inPtr.baseAddress, Int32(speech.count), outPtr.baseAddress, Int32(cap))
        }
    }
    if got > 0 {
        sendTxModem(Array(modem[0..<Int(got)]), force: false, convOut: convOut, player: player, outFormat: outFormat)
    }
}

// MARK: - Mic processing (ADDED 2026-11-29, Sal: decoded voice was clipping, sounded flat)
//
// RADE recreates the LOUDNESS of the speech it was given, so a hot or clipped mic comes out
// hot and clipped at the far end. Before the encoder (16 kHz):
//   1. Low-cut: 100 Hz 2nd-order Butterworth high-pass (rumble, handling thumps).
//   2. AGC: steers the average level toward -20 dBFS RMS (gain -12 to +18 dB). Turns down fast
//      (~20 ms), comes back up slowly (~1 s), and holds still below -55 dBFS so it doesn't
//      pump up background noise between words.
//   3. Peak limiter at -3 dBFS: instant attack, ~50 ms release. Nothing can clip.
// Python analogy: a scipy biquad, then a smoothed gain envelope, then np.clip done gently.

let kMicAgcOn = "micAgcOn"     // Station > Transmit toggle, default on

// ADDED 2026-11-29 (Sal: decoded voice understandable but not crisp; 79% of energy below 500 Hz,
// under 1% above 2 kHz). Classic SSB voice shaping, before the AGC:
//   low shelf  250 Hz  -3 dB   (less boom)
//   peaking   3000 Hz  +6 dB, Q 1.0   (presence: consonants, "crisp")
let kMicPresenceOn = "micPresenceOn"   // Settings > Transmit toggle, default OFF (comment fixed 2026-12-03)

nonisolated struct BiquadCoeffs: Sendable { var b0: Float, b1: Float, b2: Float, a1: Float, a2: Float }
nonisolated struct BiquadState: Sendable { var x1: Float = 0, x2: Float = 0, y1: Float = 0, y2: Float = 0 }

/// One sample through a biquad (Direct Form I). Python analogy: scipy.signal.lfilter, one step.
nonisolated func biquadStep(_ s: inout BiquadState, _ k: BiquadCoeffs, _ x: Float) -> Float {
    let y = k.b0 * x + k.b1 * s.x1 + k.b2 * s.x2 - k.a1 * s.y1 - k.a2 * s.y2
    s.x2 = s.x1; s.x1 = x
    s.y2 = s.y1; s.y1 = y
    return y
}

/// RBJ cookbook peaking EQ.
nonisolated func peakingEQ(fs: Float, f0: Float, gainDb: Float, q: Float) -> BiquadCoeffs {
    let a = powf(10, gainDb / 40)
    let w0 = 2 * Float.pi * f0 / fs
    let alpha = sinf(w0) / (2 * q)
    let c = cosf(w0)
    let a0 = 1 + alpha / a
    return BiquadCoeffs(b0: (1 + alpha * a) / a0, b1: -2 * c / a0, b2: (1 - alpha * a) / a0,
                        a1: -2 * c / a0, a2: (1 - alpha / a) / a0)
}

/// RBJ cookbook low shelf (slope 1).
nonisolated func lowShelfEQ(fs: Float, f0: Float, gainDb: Float) -> BiquadCoeffs {
    let a = powf(10, gainDb / 40)
    let w0 = 2 * Float.pi * f0 / fs
    let c = cosf(w0)
    let alpha = sinf(w0) / 2 * sqrtf(2)
    let sa = 2 * sqrtf(a) * alpha
    let a0 = (a + 1) + (a - 1) * c + sa
    return BiquadCoeffs(b0: a * ((a + 1) - (a - 1) * c + sa) / a0,
                        b1: 2 * a * ((a - 1) - (a + 1) * c) / a0,
                        b2: a * ((a + 1) - (a - 1) * c - sa) / a0,
                        a1: -2 * ((a - 1) + (a + 1) * c) / a0,
                        a2: ((a + 1) + (a - 1) * c - sa) / a0)
}

nonisolated let micLowShelf = lowShelfEQ(fs: 16000, f0: 250, gainDb: -3)
nonisolated let micPresence = peakingEQ(fs: 16000, f0: 3000, gainDb: 6, q: 1.0)
nonisolated let micPresenceEnabled = Atomic<Bool>(true)

nonisolated struct MicProcState: Sendable {
    var x1: Float = 0, x2: Float = 0, y1: Float = 0, y2: Float = 0   // high-pass memory
    var shelf = BiquadState()      // ADDED 2026-11-29: presence EQ memory
    var peak = BiquadState()
    var power: Float = 0.01        // smoothed mean square (starts near -20 dBFS)
    var gain: Float = 1            // AGC gain (linear)
    var limGain: Float = 1         // limiter gain (linear)
    var meterIn: Float = 0         // last chunk RMS before AGC (after low-cut)
    var meterOut: Float = 0        // last chunk RMS after AGC + limiter
    var meterPeak: Float = 0       // last chunk peak after limiter
}

nonisolated let micProc = Mutex(MicProcState())
nonisolated let micAgcEnabled = Atomic<Bool>(true)

/// RBJ cookbook high-pass, 100 Hz, Q 0.707, at 16 kHz.
nonisolated let micHpf: (b0: Float, b1: Float, b2: Float, a1: Float, a2: Float) = {
    let fs: Float = 16000, f0: Float = 100, q: Float = 0.7071
    let w0 = 2 * Float.pi * f0 / fs
    let alpha = sinf(w0) / (2 * q)
    let c = cosf(w0)
    let a0 = 1 + alpha
    return ((1 + c) / 2 / a0, -(1 + c) / a0, (1 + c) / 2 / a0, -2 * c / a0, (1 - alpha) / a0)
}()

nonisolated func resetMicProc(agcOn: Bool, presenceOn: Bool = true) {   // CHANGED 2026-11-29: + presenceOn
    micProc.withLock { $0 = MicProcState() }
    micAgcEnabled.store(agcOn, ordering: .relaxed)
    micPresenceEnabled.store(presenceOn, ordering: .relaxed)
}

/// Runs on txQueue for every mic chunk (16 kHz floats).
nonisolated func processMic(_ input: [Float]) -> [Float] {
    guard !input.isEmpty else { return input }
    let agcOn = micAgcEnabled.load(ordering: .relaxed)
    let presenceOn = micPresenceEnabled.load(ordering: .relaxed)   // ADDED 2026-11-29
    let shelfK = micLowShelf, peakK = micPresence
    let fs: Float = 16000
    let target: Float = 0.1                    // -20 dBFS RMS
    let gate: Float = 0.0018                   // -55 dBFS
    let minG: Float = 0.25, maxG: Float = 8    // -12 .. +18 dB
    let powCoef = expf(-1 / (0.10 * fs))       // 100 ms level average
    let attack = expf(-1 / (0.02 * fs))        // gain down in ~20 ms
    let release = expf(-1 / (1.0 * fs))        // gain up in ~1 s
    let limRelease = expf(-1 / (0.05 * fs))    // limiter recovers in ~50 ms
    let ceiling: Float = 0.708                 // -3 dBFS
    let k = micHpf
    return micProc.withLock { s -> [Float] in
        var out = [Float](repeating: 0, count: input.count)
        var sumIn: Float = 0, sumOut: Float = 0, peak: Float = 0
        for i in 0..<input.count {
            let x = input[i]
            var y = k.b0 * x + k.b1 * s.x1 + k.b2 * s.x2 - k.a1 * s.y1 - k.a2 * s.y2
            s.x2 = s.x1; s.x1 = x
            s.y2 = s.y1; s.y1 = y
            sumIn += y * y
            // ADDED 2026-11-29: presence EQ (before the AGC so the AGC levels the shaped voice)
            if presenceOn {
                y = biquadStep(&s.shelf, shelfK, y)
                y = biquadStep(&s.peak, peakK, y)
            }
            if agcOn {
                s.power = powCoef * s.power + (1 - powCoef) * y * y
                let rms = sqrtf(s.power)
                if rms > gate {
                    let want = min(maxG, max(minG, target / rms))
                    let c = want < s.gain ? attack : release
                    s.gain = c * s.gain + (1 - c) * want
                }
            }
            var v = y * (agcOn ? s.gain : 1)
            let a = abs(v)
            let needed: Float = a > ceiling ? ceiling / a : 1
            if needed < s.limGain {
                s.limGain = needed                                   // instant attack
            } else {
                s.limGain = min(needed, limRelease * s.limGain + (1 - limRelease))   // ease back to 1
            }
            v *= s.limGain
            out[i] = v
            sumOut += v * v
            peak = max(peak, abs(v))
        }
        let n = Float(input.count)
        s.meterIn = sqrtf(sumIn / n)
        s.meterOut = sqrtf(sumOut / n)
        s.meterPeak = peak
        return out
    }
}

/// For the COMMS readout: mic level in/out (dBFS) and current AGC gain (dB).
nonisolated func readMicMeter() -> (inDb: Float, outDb: Float, peakDb: Float, gainDb: Float) {
    micProc.withLock { s in
        (20 * log10f(max(s.meterIn, 1e-5)), 20 * log10f(max(s.meterOut, 1e-5)),
         20 * log10f(max(s.meterPeak, 1e-5)), 20 * log10f(max(s.gain, 1e-5)))
    }
}

/// Streaming sample-rate conversion of one chunk (keeps the converter's filter state).
/// Same pointer-flag pattern as LiveRx.processLiveChunk.
nonisolated func convertTxChunk(_ samples: [Float], converter: AVAudioConverter) -> [Float] {
    let inFmt = converter.inputFormat
    guard !samples.isEmpty,
          let inBuf = AVAudioPCMBuffer(pcmFormat: inFmt, frameCapacity: AVAudioFrameCount(samples.count)),
          let dst = inBuf.floatChannelData?[0] else { return [] }
    inBuf.frameLength = AVAudioFrameCount(samples.count)
    samples.withUnsafeBufferPointer { src in dst.update(from: src.baseAddress!, count: samples.count) }
    let ratio = converter.outputFormat.sampleRate / inFmt.sampleRate
    let outCap = AVAudioFrameCount(Double(samples.count) * ratio) + 64
    guard let outBuf = AVAudioPCMBuffer(pcmFormat: converter.outputFormat, frameCapacity: outCap) else { return [] }
    let fed = UnsafeMutablePointer<Bool>.allocate(capacity: 1)
    fed.initialize(to: false)
    defer { fed.deallocate() }
    var err: NSError?
    let status = converter.convert(to: outBuf, error: &err) { _, outStatus in
        if fed.pointee {
            outStatus.pointee = .noDataNow
            return nil
        }
        fed.pointee = true
        outStatus.pointee = .haveData
        return inBuf
    }
    guard status != .error, outBuf.frameLength > 0, let p = outBuf.floatChannelData?[0] else { return [] }
    return Array(UnsafeBufferPointer(start: p, count: Int(outBuf.frameLength)))
}

/// 8 kHz modem → level + limiter → hardware rate → stereo → player (after 0.3 s priming).
nonisolated func sendTxModem(_ modem8k: [Float], force: Bool, convOut: AVAudioConverter,
                             player: AVAudioPlayerNode, outFormat: AVAudioFormat) {
    let g = txGainLinear.withLock { $0 }
    let shaped = modem8k.map { txSoftLimit($0 * g) }
    let hwMono = convertTxChunk(shaped, converter: convOut)
    let primeSamples = Int(outFormat.sampleRate * 0.3)
    let toPlay: [Float]? = txPending.withLock { p -> [Float]? in
        p.append(contentsOf: hwMono)
        if txPrimed.load(ordering: .relaxed) || force || p.count >= primeSamples {
            txPrimed.store(true, ordering: .relaxed)
            guard !p.isEmpty else { return nil }
            let out = p
            p.removeAll(keepingCapacity: true)
            return out
        }
        return nil
    }
    guard let samples = toPlay,
          let buf = AVAudioPCMBuffer(pcmFormat: outFormat, frameCapacity: AVAudioFrameCount(samples.count)),
          let left = buf.floatChannelData?[0], let right = buf.floatChannelData?[1] else { return }
    buf.frameLength = AVAudioFrameCount(samples.count)
    samples.withUnsafeBufferPointer { src in
        left.update(from: src.baseAddress!, count: samples.count)
        right.update(from: src.baseAddress!, count: samples.count)
    }
    let n = samples.count
    _ = txScheduledSamples.wrappingAdd(n, ordering: .relaxed)
    player.scheduleBuffer(buf) {
        _ = txScheduledSamples.wrappingSubtract(n, ordering: .relaxed)
    }
}
