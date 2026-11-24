// RouteProbeApp.swift
// SkipZone Comms, Phase 0 spike: Route Probe (throwaway, no RADE)
// Created 2026-11-14 for iPhone 16 Pro Max, iOS 27, Digirig Mobile.
//
// Question this answers: which audio routes will iOS actually give us?
//   TX need: built-in mic IN  + USB (Digirig) OUT
//   RX need: USB (Digirig) IN + built-in speaker (or headphones) OUT
// Every outcome is a hypothesis until this app logs it on real hardware.
//
// How TX is checked without a radio: the app plays a 1 kHz tone while recording
// the built-in mic. If the tone really goes out the Digirig, the mic stays quiet.
// If iOS sneaks it out the phone speaker, the mic hears it loudly.
//
// Safety: Digirig serial PTT is NOT used. Turn the radio's VOX OFF (or unplug
// the radio from the Digirig) before running, so the test tone can't key it.
//
// Requires Info.plist key: NSMicrophoneUsageDescription
// Style: structs, enums, and free functions only. No custom classes.

import SwiftUI
import UIKit
import AVFoundation
import Synchronization
import Combine // FIX 2026-11-15: needed for .receive(on:) in Swift 6

// MARK: - Shared state between the audio thread and the UI

nonisolated struct Meter {
    var rmsSum: Float = 0
    var toneSum: Float = 0
    var count: Int = 0
}

nonisolated struct Reading {
    let rmsDb: Float
    let toneDb: Float
    let buffers: Int
}

/// Audio thread adds input levels here; the UI takes a snapshot and resets it.
nonisolated let meter = Mutex(Meter())

/// Turns the 1 kHz test tone on and off without touching the engine.
nonisolated let toneOn = Atomic<Bool>(false)

// MARK: - Test definitions

enum Want { case tx, rx, control }

struct ProbeTest: Identifiable {
    let id: String
    let title: String
    let want: Want
    let category: AVAudioSession.Category
    let mode: AVAudioSession.Mode
    let options: AVAudioSession.CategoryOptions
    let preferInput: AVAudioSession.Port?
    let speakerOverride: Bool
    let reapplyInputAfterOverride: Bool
}

func allTests() -> [ProbeTest] {
    [
        ProbeTest(id: "TX1", title: "playAndRecord, prefer built-in mic",
                  want: .tx, category: .playAndRecord, mode: .default, options: [],
                  preferInput: .builtInMic, speakerOverride: false, reapplyInputAfterOverride: false),
        ProbeTest(id: "TX2", title: "playAndRecord + measurement mode, prefer built-in mic",
                  want: .tx, category: .playAndRecord, mode: .measurement, options: [],
                  preferInput: .builtInMic, speakerOverride: false, reapplyInputAfterOverride: false),
        ProbeTest(id: "TX3", title: "multiRoute, prefer built-in mic",
                  want: .tx, category: .multiRoute, mode: .default, options: [],
                  preferInput: .builtInMic, speakerOverride: false, reapplyInputAfterOverride: false),
        ProbeTest(id: "CTRL", title: "Control: built-in mic + speaker (mic SHOULD hear tone)",
                  want: .control, category: .playAndRecord, mode: .default, options: [.defaultToSpeaker],
                  preferInput: .builtInMic, speakerOverride: true, reapplyInputAfterOverride: false),
        ProbeTest(id: "RX1", title: "USB in, speaker override, re-apply USB input (Lee's trick)",
                  want: .rx, category: .playAndRecord, mode: .default, options: [],
                  preferInput: .usbAudio, speakerOverride: true, reapplyInputAfterOverride: true),
        ProbeTest(id: "RX2", title: "multiRoute, prefer USB in",
                  want: .rx, category: .multiRoute, mode: .default, options: [],
                  preferInput: .usbAudio, speakerOverride: false, reapplyInputAfterOverride: false),
        ProbeTest(id: "RX3", title: "Baseline: playAndRecord, USB in, no override",
                  want: .rx, category: .playAndRecord, mode: .default, options: [],
                  preferInput: .usbAudio, speakerOverride: false, reapplyInputAfterOverride: false),
    ]
}

// MARK: - Audio session helpers

func setPreferredInput(_ want: AVAudioSession.Port) -> String {
    let s = AVAudioSession.sharedInstance()
    guard let port = s.availableInputs?.first(where: { $0.portType == want }) else {
        return "Preferred input \(want.rawValue) NOT in availableInputs"
    }
    do {
        try s.setPreferredInput(port)
        return "setPreferredInput(\(port.portName)) OK"
    } catch {
        return "setPreferredInput(\(port.portName)) FAILED: \(error.localizedDescription)"
    }
}

func configureSession(_ t: ProbeTest) -> [String] {
    var log: [String] = []
    let s = AVAudioSession.sharedInstance()
    do {
        try s.setActive(false, options: .notifyOthersOnDeactivation)
    } catch {
        log.append("setActive(false): \(error.localizedDescription)")
    }
    do {
        try s.setCategory(t.category, mode: t.mode, options: t.options)
        try s.setPreferredSampleRate(48_000)
        try s.setPreferredIOBufferDuration(0.02)
        try s.setActive(true)
    } catch {
        log.append("ERROR session setup: \(error)")
        return log
    }
    if let want = t.preferInput {
        log.append(setPreferredInput(want))
    }
    if t.speakerOverride {
        do {
            try s.overrideOutputAudioPort(.speaker)
            log.append("overrideOutputAudioPort(.speaker) OK")
        } catch {
            log.append("overrideOutputAudioPort(.speaker) FAILED: \(error.localizedDescription)")
        }
    } else if t.category == .playAndRecord {
        try? s.overrideOutputAudioPort(.none)
    }
    if t.reapplyInputAfterOverride, let want = t.preferInput {
        log.append("Re-apply: " + setPreferredInput(want))
    }
    return log
}

func describeRoute() -> [String] {
    let s = AVAudioSession.sharedInstance()
    var out: [String] = []
    out.append("  category=\(s.category.rawValue) mode=\(s.mode.rawValue) sr=\(Int(s.sampleRate)) " +
               "inCh=\(s.inputNumberOfChannels) outCh=\(s.outputNumberOfChannels) " +
               "maxOutCh=\(s.maximumOutputNumberOfChannels)")
    for p in s.currentRoute.inputs {
        out.append("  IN : \(p.portType.rawValue) \"\(p.portName)\" ch=\(p.channels?.count ?? 0)")
    }
    for p in s.currentRoute.outputs {
        let chans = p.channels?.map { String($0.channelNumber) }.joined(separator: ",") ?? "-"
        out.append("  OUT: \(p.portType.rawValue) \"\(p.portName)\" channels[\(chans)]")
    }
    return out
}

func routeChangeReason(_ note: Notification) -> String {
    guard let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
          let reason = AVAudioSession.RouteChangeReason(rawValue: raw) else { return "unknown" }
    switch reason {
    case .newDeviceAvailable: return "newDeviceAvailable"
    case .oldDeviceUnavailable: return "oldDeviceUnavailable"
    case .categoryChange: return "categoryChange"
    case .override: return "override"
    case .wakeFromSleep: return "wakeFromSleep"
    case .noSuitableRouteForCategory: return "noSuitableRouteForCategory"
    case .routeConfigurationChange: return "routeConfigurationChange"
    case .unknown: return "unknown"
    @unknown default: return "other(\(raw))"
    }
}

func modelIdentifier() -> String {
    var info = utsname()
    uname(&info)
    return withUnsafeBytes(of: &info.machine) { raw in
        String(decoding: raw.prefix(while: { $0 != 0 }), as: UTF8.self)
    }
}

func startupInfo() -> [String] {
    let s = AVAudioSession.sharedInstance()
    try? s.setCategory(.playAndRecord, mode: .default, options: [])
    try? s.setActive(true)
    var out = ["SkipZone Comms Route Probe",
               "Date: \(Date().formatted())",
               "iOS \(UIDevice.current.systemVersion), model \(modelIdentifier())",
               "Available inputs:"]
    for p in s.availableInputs ?? [] {
        out.append("  \(p.portType.rawValue) \"\(p.portName)\"")
    }
    out.append("Current route:")
    out += describeRoute()
    return out
}

// MARK: - DSP (runs on the audio thread, so nonisolated)

nonisolated func db(_ amplitude: Float) -> Float {
    20 * log10f(max(amplitude, 1e-6))
}

/// Goertzel filter: amplitude of one frequency in a buffer (about 1.0 for a full-scale sine).
nonisolated func goertzelAmp(_ x: UnsafePointer<Float>, _ n: Int, freq: Float, fs: Float) -> Float {
    let coeff = 2 * cosf(2 * Float.pi * freq / fs)
    var s1: Float = 0
    var s2: Float = 0
    for i in 0..<n {
        let s0 = x[i] + coeff * s1 - s2
        s2 = s1
        s1 = s0
    }
    let power = s1 * s1 + s2 * s2 - coeff * s1 * s2
    return 2 * sqrtf(max(power, 0)) / Float(n)
}

nonisolated func makeTapBlock(sampleRate: Double) -> AVAudioNodeTapBlock {
    let fs = Float(sampleRate)
    return { buffer, _ in
        guard let ch = buffer.floatChannelData?[0] else { return }
        let n = Int(buffer.frameLength)
        guard n > 0 else { return }
        var sum: Float = 0
        for i in 0..<n { sum += ch[i] * ch[i] }
        let rms = sqrtf(sum / Float(n))
        let tone = goertzelAmp(ch, n, freq: 1000, fs: fs)
        meter.withLock { m in
            m.rmsSum += rms
            m.toneSum += tone
            m.count += 1
        }
    }
}

/// 1 kHz sine. Phase comes from the sample timestamp, so no captured state.
/// CHANGED 2026-11-15: amplitude is now a parameter (0.9 for radio routes, 0.25 for the speaker).
nonisolated func makeToneBlock(sampleRate: Double, amplitude: Float) -> AVAudioSourceNodeRenderBlock {
    let step = 2 * Double.pi * 1000 / sampleRate
    return { _, timestamp, frameCount, audioBufferList in
        let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
        let on = toneOn.load(ordering: .relaxed)
        let t0 = timestamp.pointee.mSampleTime
        for buffer in buffers {
            guard let data = buffer.mData?.assumingMemoryBound(to: Float.self) else { continue }
            for f in 0..<Int(frameCount) {
                data[f] = on ? Float(sin(step * (t0 + Double(f)))) * amplitude : 0 // CHANGED 2026-11-15
            }
        }
        return noErr
    }
}

nonisolated func takeMeter() -> Reading {
    let m = meter.withLock { m -> Meter in
        let copy = m
        m = Meter()
        return copy
    }
    guard m.count > 0 else { return Reading(rmsDb: -120, toneDb: -120, buffers: 0) }
    return Reading(rmsDb: db(m.rmsSum / Float(m.count)),
                   toneDb: db(m.toneSum / Float(m.count)),
                   buffers: m.count)
}

// MARK: - Engine

func startEngine(amplitude: Float) throws -> AVAudioEngine { // CHANGED 2026-11-15: amplitude parameter
    let engine = AVAudioEngine()
    let input = engine.inputNode
    let inFmt = input.outputFormat(forBus: 0)
    let outRate = engine.outputNode.outputFormat(forBus: 0).sampleRate
    let rate = outRate > 0 ? outRate : 48_000
    guard let toneFmt = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1) else {
        throw NSError(domain: "RouteProbe", code: 1, userInfo: [NSLocalizedDescriptionKey: "bad tone format"])
    }
    let src = AVAudioSourceNode(format: toneFmt, renderBlock: makeToneBlock(sampleRate: rate, amplitude: amplitude)) // CHANGED 2026-11-15
    engine.attach(src)
    engine.connect(src, to: engine.mainMixerNode, format: toneFmt)
    if inFmt.channelCount > 0 && inFmt.sampleRate > 0 {
        input.installTap(onBus: 0, bufferSize: 4096, format: inFmt,
                         block: makeTapBlock(sampleRate: inFmt.sampleRate))
    }
    engine.prepare()
    try engine.start()
    return engine
}

// MARK: - Verdicts

func portList(_ ports: [AVAudioSessionPortDescription]) -> String {
    ports.map { $0.portType.rawValue }.joined(separator: "+")
}

func verdict(_ t: ProbeTest, quiet: Reading, loud: Reading) -> String {
    let route = AVAudioSession.sharedInstance().currentRoute
    let ins = Set(route.inputs.map(\.portType))
    let outs = Set(route.outputs.map(\.portType))
    let got = "got IN \(portList(route.inputs)) / OUT \(portList(route.outputs))"
    let delta = loud.toneDb - quiet.toneDb
    let deltaText = String(format: "%+.1f dB", delta)
    if loud.buffers == 0 { return "NO INPUT AUDIO ARRIVED (\(got))" }

    switch t.want {
    case .tx:
        let routeOK = ins.contains(.builtInMic) && outs.contains(.usbAudio)
        if routeOK && delta < 6 {
            return "PASS: mic IN + USB OUT, and the mic did not hear the tone (\(deltaText))"
        } else if routeOK {
            return "CHECK: route claims USB out, but the mic heard the tone (\(deltaText)). Did the phone beep?"
        } else {
            return "FAIL: wanted IN builtInMic / OUT usbAudio, \(got)"
        }
    case .rx:
        let routeOK = ins.contains(.usbAudio) &&
            (outs.contains(.builtInSpeaker) || outs.contains(.headphones))
        return routeOK
            ? "PASS (route): USB IN + speaker/headphones OUT. Confirm by ear: did the phone beep?"
            : "FAIL: wanted IN usbAudio / OUT speaker or headphones, \(got)"
    case .control:
        return delta >= 10
            ? "Detector OK: built-in mic heard the speaker tone (\(deltaText))"
            : "Detector WEAK (\(deltaText)): treat TX loopback results with caution"
    }
}

// MARK: - Test runner

func runTest(_ t: ProbeTest) async -> [String] {
    var log = ["", "=== \(t.id): \(t.title) ==="]
    log += configureSession(t)
    try? await Task.sleep(for: .milliseconds(600)) // let the route settle
    log.append("Route after setup:")
    log += describeRoute()

    // CHANGED 2026-11-15: loud tone for radio routes (QMX VOX needs it), gentle tone for the speaker.
    let amplitude: Float = t.speakerOverride ? 0.25 : 0.9
    log.append(String(format: "Tone level: %.2f (%.1f dBFS)", amplitude, db(amplitude)))

    let engine: AVAudioEngine
    do {
        engine = try startEngine(amplitude: amplitude)
    } catch {
        log.append("ERROR engine start: \(error)")
        return log
    }

    toneOn.store(false, ordering: .relaxed)
    _ = takeMeter()
    try? await Task.sleep(for: .seconds(1))
    let quiet = takeMeter()

    toneOn.store(true, ordering: .relaxed)
    try? await Task.sleep(for: .seconds(3))
    let loud = takeMeter()
    toneOn.store(false, ordering: .relaxed)

    log.append("Route while running:")
    log += describeRoute()
    engine.inputNode.removeTap(onBus: 0)
    engine.stop()

    log.append(String(format: "Input, tone OFF: rms %.1f dBFS, 1 kHz %.1f dBFS (%d buffers)",
                      quiet.rmsDb, quiet.toneDb, quiet.buffers))
    log.append(String(format: "Input, tone ON : rms %.1f dBFS, 1 kHz %.1f dBFS (%d buffers)",
                      loud.rmsDb, loud.toneDb, loud.buffers))
    log.append(verdict(t, quiet: quiet, loud: loud))
    return log
}

// MARK: - UI

@main
struct RouteProbeApp: App {
    var body: some Scene {
        WindowGroup { ProbeView() }
    }
}

struct ProbeView: View {
    @State private var log: [String] = []
    @State private var running = false

    private var logText: String { log.joined(separator: "\n") }

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                Text("Plug in the Digirig. Radio VOX OFF. Volume up.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                HStack {
                    Button("Run All") { Task { await runAll() } }
                        .buttonStyle(.borderedProminent)
                        .disabled(running)
                    Button("Copy") { UIPasteboard.general.string = logText }
                    ShareLink(item: logText)
                    Button("Clear") { log.removeAll() }
                }
                List(allTests()) { t in
                    Button {
                        Task { await runOne(t) }
                    } label: {
                        VStack(alignment: .leading) {
                            Text(t.id).bold()
                            Text(t.title).font(.caption)
                        }
                    }
                    .disabled(running)
                }
                .frame(height: 260)
                ScrollView {
                    Text(logText)
                        .font(.system(.caption2, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                }
            }
            .navigationTitle("Route Probe")
        }
        .task {
            let granted = await AVAudioApplication.requestRecordPermission()
            if log.isEmpty { log = startupInfo() }
            log.append("Mic permission: \(granted ? "granted" : "DENIED (tests will show no input)")")
        }
        .onReceive(NotificationCenter.default
            .publisher(for: AVAudioSession.routeChangeNotification)
            .receive(on: DispatchQueue.main)) { note in
            log.append("  [route change] \(routeChangeReason(note))")
        }
    }

    private func runOne(_ t: ProbeTest) async {
        running = true
        log += await runTest(t)
        running = false
    }

    private func runAll() async {
        running = true
        for t in allTests() {
            log += await runTest(t)
        }
        log += ["", "=== Run All finished ==="] // FIX 2026-11-15: append() takes one item
        running = false
    }
}
