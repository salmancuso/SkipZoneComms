//
//  LiveRx.swift
//  SkipZone Comms: Phase 1 step 3, live RADE receive from the radio.
//  Radio (USB) in → 8 kHz → streaming RADE receiver → 16 kHz speech → AirPods.
//  Created 2026-11-24 by Claude for Sal Mancuso (W6SAL).
//
//  Structs and free functions only (no classes). We only HOLD Apple's audio objects.
//  Python analogy: LiveRx is a namedtuple of open handles; startLiveRx/stopLiveRx are
//  the "open"/"close" functions; the audio callback is like a thread feeding a queue.
//
//  Audio route rules come from docs/Phase0-Audio-Matrix.md:
//   - RX route = .playAndRecord + .allowBluetoothA2DP, preferred input = radio.
//   - Radios show up as a wired headset (.headsetMic in, .headphones out).
//   - setPreferredInput can "succeed" and be ignored: always read the route back.
//   - Never send received audio into the radio (VOX would key it): speech is muted
//     unless the output is NOT radio-like, and the radio input is never wired to the output.
//

import Foundation
import AVFoundation
import Synchronization

// MARK: - Shared state (audio queue writes, screen reads)

nonisolated struct LiveStatus: Sendable {
    var running = false
    var sync = false
    var snrDb: Float = 0
    var freqOffsetHz: Float = 0
    var inputDbfs: Float = -120
    var eooCount: Int32 = 0
    var syncPercent: Double = 0
    var speechSeconds: Double = 0
    var inSeconds: Double = 0
    var dropped = 0
    // ADDED 2026-11-25 (feature C2): last callsign decoded from an End of Over frame
    var lastCallsign = ""
    var lastCallsignSnrDb: Float = 0
    var lastCallsignTime: Date? = nil
}

/// ADDED 2026-11-25 (feature C2): decode the callsign from the receiver's most recent
/// End of Over frame. nil if it didn't decode. Call on rxQueue (or the stream test's thread).
nonisolated func decodeLastCallsign(_ rx: OpaquePointer) -> String? {
    var bits = [Float](repeating: 0, count: 256)
    let nBits = Int(bits.withUnsafeMutableBufferPointer { szc_rx_last_eoo_bits(rx, $0.baseAddress, 256) })
    guard nBits > 0 else { return nil }
    var out = [CChar](repeating: 0, count: 16)
    let len = bits.withUnsafeBufferPointer { b in
        out.withUnsafeMutableBufferPointer { o in
            szc_decode_callsign(b.baseAddress, Int32(min(nBits, 256)), o.baseAddress, 16)
        }
    }
    guard len > 0 else { return nil }
    return out.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }
}

nonisolated let liveStatus = Mutex(LiveStatus())
nonisolated func readLiveStatus() -> LiveStatus { liveStatus.withLock { s in s } }

// One serial queue does all decoding (JS8 lesson: one queue for audio work).
nonisolated let rxQueue = DispatchQueue(label: "com.salvatorepuccimancuso.SkipZoneComms.rx",
                                        qos: .userInitiated)

// Small jitter buffer for speech: collect 0.3 s before (re)starting playback.
nonisolated let pendingSpeech = Mutex<[Float]>([])
nonisolated let scheduledSamples = Atomic<Int>(0)
nonisolated let speechPrimeSamples = 4800          // 0.3 s at 16 kHz

// ADDED 2026-11-25: radio input trim (linear gain), set from the screen, read on rxQueue.
// It fixes too-quiet / too-hot radio audio; it can't improve SNR (RADE decodes on SNR).
nonisolated let inputTrimLinear = Mutex<Float>(1.0)

nonisolated func setInputTrim(db: Float) {
    let linear = powf(10, db / 20)
    inputTrimLinear.withLock { $0 = linear }
}

// MARK: - The handles that must stay alive while receiving

struct LiveRx {
    let engine: AVAudioEngine
    let player: AVAudioPlayerNode
    let eq: AVAudioUnitEQ          // ADDED 2026-11-25: speech bass/mid/treble + volume
    let rx: OpaquePointer          // szc_rx handle (C)
    let radioName: String
    let sampleRate: Double
}

// MARK: - Session helpers

private let radioInputPorts: [AVAudioSession.Port] = [.headsetMic, .usbAudio, .lineIn]

// MARK: - D8 (ADDED 2026-11-25): audio session work off the main thread
//
// Xcode's purple "AVAudioSession Hang Risk" warnings: setCategory / setActive /
// setPreferredInput can block for a moment while iOS switches routes, so they shouldn't run on
// the main (UI) thread. They now run on one serial background queue, in order, and the UI
// awaits the result. Python analogy: run_in_executor(single_worker_pool, blocking_call).

nonisolated let audioSessionQueue = DispatchQueue(label: "SkipZoneComms.audioSession", qos: .userInitiated)

/// Runs blocking audio-session work on audioSessionQueue and waits for its result.
nonisolated func onAudioSessionQueue<T: Sendable>(_ work: @escaping @Sendable () -> T) async -> T {
    await withCheckedContinuation { continuation in
        audioSessionQueue.async { continuation.resume(returning: work()) }
    }
}

nonisolated func prepareSessionForPickerBlocking() {
    let s = AVAudioSession.sharedInstance()
    // ADDED 2026-11-29: fully let go of the previous session first (e.g. the .multiRoute TX session,
    // which has no Bluetooth) so iOS re-offers Bluetooth headphones after a PTT over.
    try? s.setActive(false, options: .notifyOthersOnDeactivation)
    try? s.setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothA2DP])
    try? s.setActive(true)
}

/// Call when the Live RX screen appears so AirPods show up in the route picker.
/// CHANGED 2026-11-25 (D8): now queued on audioSessionQueue (same calls as before).
func prepareSessionForPicker() {
    // let s = AVAudioSession.sharedInstance()
    // try? s.setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothA2DP])
    // try? s.setActive(true)
    audioSessionQueue.async { prepareSessionForPickerBlocking() }
}

/// "IN: QMX Transceiver · OUT: AirPods Pro"
func currentRouteText() -> String {
    let r = AVAudioSession.sharedInstance().currentRoute
    let ins = r.inputs.map(\.portName).joined(separator: "+")
    let outs = r.outputs.map(\.portName).joined(separator: "+")
    return "IN: \(ins.isEmpty ? "none" : ins) · OUT: \(outs.isEmpty ? "none" : outs)"
}

/// D8: the blocking part of configureLiveRxSession, unchanged, run on audioSessionQueue.
nonisolated func configureLiveRxSessionBlocking() -> (ok: Bool, message: String, radioName: String) {
    let s = AVAudioSession.sharedInstance()
    try? s.setActive(false, options: .notifyOthersOnDeactivation)
    do {
        try s.setCategory(.playAndRecord, mode: .default, options: [.allowBluetoothA2DP])
        try s.setPreferredSampleRate(48_000)
        try s.setPreferredIOBufferDuration(0.02)
        try s.setActive(true)
    } catch {
        return (false, "Audio session error: \(error.localizedDescription)", "")
    }
    try? s.overrideOutputAudioPort(.none)

    let radioPorts: [AVAudioSession.Port] = [.headsetMic, .usbAudio, .lineIn]   // same as radioInputPorts
    guard let radio = s.availableInputs?.first(where: { radioPorts.contains($0.portType) }) else {
        return (false, "No radio found. Plug the radio into the iPhone's USB-C port.", "")
    }
    do { try s.setPreferredInput(radio) } catch {
        return (false, "Couldn't select \(radio.portName): \(error.localizedDescription)", "")
    }
    return (true, "", radio.portName)
}

/// RX route from the audio matrix. Returns the radio's name, or an error message.
/// CHANGED 2026-11-25 (D8): the blocking session calls moved to configureLiveRxSessionBlocking()
/// on audioSessionQueue; the 400 ms settle + read-back below are unchanged.
func configureLiveRxSession() async -> (ok: Bool, message: String, radioName: String) {
    let s = AVAudioSession.sharedInstance()
    let setup = await onAudioSessionQueue { configureLiveRxSessionBlocking() }
    guard setup.ok else { return setup }
    let radioName = setup.radioName
    try? await Task.sleep(for: .milliseconds(400))     // let the route settle

    // Read back: iOS can silently keep another input. (Reading the route is quick; fine on main.)
    let ins = s.currentRoute.inputs
    guard ins.contains(where: { $0.portName == radioName }) else {
        let got = ins.map(\.portName).joined(separator: "+")
        return (false, "iOS kept the input on \(got). Unplug and replug the radio, then try again.", "")
    }
    return (true, "", radioName)
}

// MARK: - Start / stop

func startLiveRx() async -> (live: LiveRx?, message: String) {
    let session = await configureLiveRxSession()
    guard session.ok else { return (nil, session.message) }

    let engine = AVAudioEngine()
    let input = engine.inputNode
    let inFmt = input.outputFormat(forBus: 0)
    guard inFmt.channelCount > 0, inFmt.sampleRate > 0 else {
        return (nil, "No input audio format from \(session.radioName).")
    }
    guard let monoFmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: inFmt.sampleRate,
                                      channels: 1, interleaved: false),
          let fmt8k = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 8000,
                                    channels: 1, interleaved: false),
          let speechFmt = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000,
                                        channels: 1, interleaved: false),
          let converter = AVAudioConverter(from: monoFmt, to: fmt8k) else {
        return (nil, "Couldn't set up the audio formats.")
    }
    guard let rx = szc_rx_open(0) else {                // 0 = RADE V1
        return (nil, "RADE receiver failed to open.")
    }

    resetLiveState()

    // Speech player → EQ → mixer → output. The radio input is NOT connected to the output.
    // CHANGED 2026-11-25: EQ node inserted between the player and the mixer.
    let player = AVAudioPlayerNode()
    let eq = makeSpeechEQ()
    engine.attach(player)
    engine.attach(eq)
    engine.connect(player, to: eq, format: speechFmt)
    engine.connect(eq, to: engine.mainMixerNode, format: speechFmt)
    player.volume = speechOutputCheck().ok ? 1 : 0       // muted if the output is the radio

    input.installTap(onBus: 0, bufferSize: 4096, format: inFmt,
                     block: makeLiveTapBlock(converter: converter, rx: rx,
                                             player: player, speechFormat: speechFmt))
    engine.prepare()
    do {
        try engine.start()
    } catch {
        input.removeTap(onBus: 0)
        szc_rx_close(rx)
        return (nil, "Audio engine didn't start: \(error.localizedDescription)")
    }
    player.play()
    liveStatus.withLock { $0.running = true }

    let live = LiveRx(engine: engine, player: player, eq: eq, rx: rx,
                      radioName: session.radioName, sampleRate: inFmt.sampleRate)
    return (live, "Listening to \(session.radioName) at \(Int(inFmt.sampleRate)) Hz, \(inFmt.channelCount) ch.")
}

func stopLiveRx(_ live: LiveRx) {
    live.engine.inputNode.removeTap(onBus: 0)
    live.player.stop()
    live.engine.stop()
    let rx = live.rx
    rxQueue.sync { szc_rx_close(rx) }     // waits for queued chunks, then frees the receiver
    liveStatus.withLock { $0.running = false; $0.sync = false }
}

// ADDED 2026-11-25: three-band speech EQ. Speech is 16 kHz, so content tops out at 8 kHz.
func makeSpeechEQ() -> AVAudioUnitEQ {
    let eq = AVAudioUnitEQ(numberOfBands: 3)
    let bass = eq.bands[0]
    bass.filterType = .lowShelf
    bass.frequency = 250
    bass.gain = 0
    bass.bypass = false
    let mid = eq.bands[1]
    mid.filterType = .parametric
    mid.frequency = 1500
    mid.bandwidth = 1.5              // octaves
    mid.gain = 0
    mid.bypass = false
    let treble = eq.bands[2]
    treble.filterType = .highShelf
    treble.frequency = 3500
    treble.gain = 0
    treble.bypass = false
    eq.globalGain = 0                // speech volume boost (dB)
    return eq
}

// ADDED 2026-11-25: apply the screen's speech settings (dB). Safe to call while running.
func applySpeechAudio(_ live: LiveRx, bassDb: Float, midDb: Float, trebleDb: Float, volumeDb: Float) {
    live.eq.bands[0].gain = bassDb
    live.eq.bands[1].gain = midDb
    live.eq.bands[2].gain = trebleDb
    live.eq.globalGain = volumeDb
}

/// ADDED 2026-12-07 (Sal): set just before receive restarts after a PTT over, so the waterfall keeps
/// its history instead of clearing. A Start receiving tap by the user still clears it.
nonisolated let keepWaterfallOnNextStart = Atomic<Bool>(false)

nonisolated func resetLiveState() {
    liveStatus.withLock { $0 = LiveStatus() }
    pendingSpeech.withLock { $0.removeAll() }
    scheduledSamples.store(0, ordering: .relaxed)
    // resetWaterfall()   // ADDED 2026-11-25 (feature B)
    // CHANGED 2026-12-07 (Sal): skip the clear once when resuming after an over
    if !keepWaterfallOnNextStart.exchange(false, ordering: .relaxed) {
        resetWaterfall()
    }
}

// MARK: - Audio thread → decode queue

/// Built in a nonisolated function so the block is NOT tied to the main thread.
nonisolated func makeLiveTapBlock(converter: AVAudioConverter, rx: OpaquePointer,
                                  player: AVAudioPlayerNode,
                                  speechFormat: AVAudioFormat) -> AVAudioNodeTapBlock {
    return { buffer, _ in
        guard let ch0 = buffer.floatChannelData?[0] else { return }   // channel 1 of the radio
        let n = Int(buffer.frameLength)
        guard n > 0 else { return }
        let samples = Array(UnsafeBufferPointer(start: ch0, count: n))  // copy, then get off the audio thread
        rxQueue.async {
            processLiveChunk(samples, converter: converter, rx: rx,
                             player: player, speechFormat: speechFormat)
        }
    }
}

/// Runs on rxQueue: level meter → resample to 8 kHz → RADE → speech to the player.
nonisolated func processLiveChunk(_ samples: [Float], converter: AVAudioConverter, rx: OpaquePointer,
                                  player: AVAudioPlayerNode, speechFormat: AVAudioFormat) {
    // ADDED 2026-11-25: radio input trim (clamped to +/-1.0, like a real sound card).
    let trim = inputTrimLinear.withLock { $0 }
    let samples = trim == 1.0 ? samples : samples.map { max(-1.0, min(1.0, $0 * trim)) }

    // Input level (dBFS RMS, after trim), same yardstick as the Route Probe (-47 dBFS = live 40 m band).
    var sumSq: Float = 0
    for s in samples { sumSq += s * s }
    let rms = (sumSq / Float(max(samples.count, 1))).squareRoot()
    let dbfs = 20 * log10f(max(rms, 1e-6))

    // Hardware rate → 8 kHz mono.
    let monoFmt = converter.inputFormat
    guard let inBuf = AVAudioPCMBuffer(pcmFormat: monoFmt, frameCapacity: AVAudioFrameCount(samples.count)),
          let dst = inBuf.floatChannelData?[0] else { return }
    inBuf.frameLength = AVAudioFrameCount(samples.count)
    samples.withUnsafeBufferPointer { src in dst.update(from: src.baseAddress!, count: samples.count) }

    let outCap = AVAudioFrameCount(Double(samples.count) * 8000.0 / monoFmt.sampleRate) + 64
    guard let outBuf = AVAudioPCMBuffer(pcmFormat: converter.outputFormat, frameCapacity: outCap) else { return }
    // "Have we handed over this chunk yet?" flag. A pointer instead of a captured var,
    // because the SDK may mark the converter's callback as concurrent.
    let fed = UnsafeMutablePointer<Bool>.allocate(capacity: 1)
    fed.initialize(to: false)
    defer { fed.deallocate() }
    var convError: NSError?
    let convStatus = converter.convert(to: outBuf, error: &convError) { _, outStatus in
        if fed.pointee {
            outStatus.pointee = .noDataNow        // keep filter state for the next chunk
            return nil
        }
        fed.pointee = true
        outStatus.pointee = .haveData
        return inBuf
    }
    let n8 = Int(outBuf.frameLength)
    guard convStatus != .error, n8 > 0, let p8 = outBuf.floatChannelData?[0] else {
        liveStatus.withLock { $0.inputDbfs = dbfs }
        return
    }

    waterfallPush(p8, count: n8)   // ADDED 2026-11-25 (feature B): same 8 kHz audio the decoder sees

    // RADE streaming receiver.
    let cap = Int(szc_rx_speech_cap(rx, Int32(n8)))
    var speech = [Float](repeating: 0, count: max(cap, 1))
    var st = szc_rx_status()
    let got = speech.withUnsafeMutableBufferPointer { out in
        szc_rx_push(rx, p8, Int32(n8), out.baseAddress, Int32(cap), &st)
    }

    if got > 0 {
        queueSpeech(Array(speech[0..<Int(got)]), force: false, player: player, format: speechFormat)
    } else if st.sync == 0 {
        queueSpeech([], force: true, player: player, format: speechFormat)   // play the tail of an over
    }

    // ADDED 2026-11-25 (feature C2): End of Over → who was that?
    let heardCall: String? = st.eoo != 0 ? decodeLastCallsign(rx) : nil

    liveStatus.withLock { s in
        if let call = heardCall {
            s.lastCallsign = call
            s.lastCallsignSnrDb = s.snrDb          // last in-sync SNR before the over ended
            s.lastCallsignTime = Date()
            reporterSendReceive(callsign: call, snr: Int(s.snrDb.rounded()))   // like FreeDV
            // ADDED 2026-11-25: map shot lands on me
            let me = UserDefaults.standard.string(forKey: "stationCallsign") ?? ""
            queueMapShot(from: call, toSid: nil, toCallsign: me, snr: Int(s.snrDb.rounded()))
        }
        s.inputDbfs = dbfs
        s.sync = st.sync != 0
        if s.sync {
            s.snrDb = st.snr_db
            s.freqOffsetHz = st.freq_offset_hz
        }
        s.eooCount = st.total_eoo
        s.syncPercent = st.total_symbols > 0
            ? 100.0 * Double(st.total_sync_symbols) / Double(st.total_symbols) : 0
        s.speechSeconds = Double(st.total_speech_samples) / 16000.0
        s.inSeconds = Double(st.total_in_samples) / 8000.0
        s.dropped += Int(st.dropped_samples)
    }
}

/// Jitter buffer: when nothing is playing, wait for 0.3 s of speech before starting,
/// so small timing wobbles in the radio audio don't cause stutters.
nonisolated func queueSpeech(_ chunk: [Float], force: Bool,
                             player: AVAudioPlayerNode, format: AVAudioFormat) {
    let toPlay: [Float]? = pendingSpeech.withLock { pending -> [Float]? in
        pending.append(contentsOf: chunk)
        let playingAhead = scheduledSamples.load(ordering: .relaxed) > 0
        if !pending.isEmpty && (force || playingAhead || pending.count >= speechPrimeSamples) {
            let out = pending
            pending.removeAll(keepingCapacity: true)
            return out
        }
        return nil
    }
    guard let samples = toPlay,
          let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
          let dst = buf.floatChannelData?[0] else { return }
    buf.frameLength = AVAudioFrameCount(samples.count)
    samples.withUnsafeBufferPointer { src in dst.update(from: src.baseAddress!, count: samples.count) }
    let n = samples.count
    _ = scheduledSamples.wrappingAdd(n, ordering: .relaxed)
    player.scheduleBuffer(buf) {
        _ = scheduledSamples.wrappingSubtract(n, ordering: .relaxed)
    }
}
