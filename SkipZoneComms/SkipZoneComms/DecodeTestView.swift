//
//  DecodeTestView.swift
//  SkipZone Comms: screen for the Phase 0 decode test.
//  Decode button → background decode → results → Play.
//  Created 2026-11-24 by Claude for Sal Mancuso (W6SAL).
//

import SwiftUI
import AVFoundation
import UIKit   // ADDED 2026-11-27: keep the screen awake in Diagnostics (tests and TX)

struct DecodeTestView: View {
    @State private var report: DecodeReport? = nil
    @State private var isDecoding = false
    @State private var player: AVAudioPlayer? = nil   // Apple's player; we only hold it
    @State private var status = "Decodes a 60 s off-air RADE recording on this device."
    // ADDED 2026-11-24: Phase 1 step 2 stream test
    @State private var streamReport: StreamReport? = nil
    @State private var isStreaming = false
    // ADDED 2026-11-27: Phase 2 TX-0 encoder loopback test
    @State private var txReport: TxTestReport? = nil
    @State private var isTxTesting = false
    @State private var txStreamReport: TxTestReport? = nil   // ADDED 2026-11-27 (TX-2a)
    @State private var isTxStreaming = false                 // ADDED 2026-11-27 (TX-2a)
    @AppStorage("stationCallsign") private var myCallsign = ""
    // ADDED 2026-11-27: Phase 2 TX-1 (play the RADE file into the radio)
    // CHANGED 2026-11-27: shares Station > Transmit's TX audio level (was its own "txTestLevelDb")
    // @AppStorage(kTxLevelDb) private var txLevelDb: Double = 0
    @AppStorage(kTxLevelDb) private var txLevelDb: Double = 5   // CHANGED 2026-12-07 (Sal): default +5 dB
    @State private var txPlayer: TxFilePlayer? = nil
    @State private var txPlayEnds = Date.distantPast
    @State private var showTxChecklist = false
    @State private var txPlayNote = ""

    var body: some View {
        ScrollView {   // ADDED 2026-11-24: two result cards need scrolling
        VStack(alignment: .leading, spacing: 16) {
            Text("SkipZone Comms")
                .font(.largeTitle).bold()
            // Text("Decode test (Phase 0)")
            Text("Diagnostics")   // CHANGED 2026-12-03 (Sal): no developer phase names
                .font(.headline)
                .foregroundStyle(.secondary)
            // ADDED 2026-12-03 (Sal)
            Text("Tools for checking the decoder and transmitter. Use a dummy load for anything that transmits.")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button {
                startDecode()
            } label: {
                Label(isDecoding ? "Decoding..." : "Decode test recording",
                      systemImage: "waveform")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(isDecoding || isStreaming)   // CHANGED 2026-11-24: also wait for stream test

            if isDecoding {
                ProgressView()
            }

            if let r = report {
                resultsView(r)
            }

            // ADDED 2026-11-24: Phase 1 step 2 stream test button + card
            Button {
                startStreamTest()
            } label: {
                Label(isStreaming ? "Streaming..." : "Stream test (20 ms chunks)",
                      systemImage: "dot.radiowaves.left.and.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .disabled(isDecoding || isStreaming)

            if isStreaming {
                ProgressView()
            }

            if let s = streamReport {
                streamResultsView(s)
            }

            // ADDED 2026-11-27: Phase 2 TX-0 (encode on the iPhone, then decode our own signal)
            Button {
                startTxTest()
            } label: {
                Label(isTxTesting ? "Encoding..." : "TX encoder test (loopback)",
                      systemImage: "mic.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(isDecoding || isStreaming || isTxTesting)

            if isTxTesting {
                ProgressView()
            }

            if let t = txReport {
                txResultsView(t)
            }

            // ADDED 2026-11-27: Phase 2 TX-2a (streaming encoder, odd-sized chunks like the mic)
            Button {
                startTxStreamTest()
            } label: {
                Label(isTxStreaming ? "Streaming..." : "TX streaming encoder test",
                      systemImage: "waveform.badge.mic")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.indigo)
            .disabled(isDecoding || isStreaming || isTxTesting || isTxStreaming)

            if isTxStreaming {
                ProgressView()
            }

            if let t = txStreamReport {
                txResultsView(t, title: "TX streaming encoder test")
            }

            txPlayCard   // ADDED 2026-11-27: TX-1

            Text(status)
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding()
        }   // ScrollView
        // ADDED 2026-11-27: no auto-lock while in Diagnostics (a locked screen suspends the app and
        // cuts off a transmission). Receive's own keep-awake on COMMS is unchanged.
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            if activeLiveRx == nil { UIApplication.shared.isIdleTimerDisabled = false }
        }
    }

    // ADDED 2026-11-24: results card for the stream test
    @ViewBuilder
    private func streamResultsView(_ s: StreamReport) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Stream test").font(.headline)
            if s.ok {
                Text("Chunks: \(s.pushes) x \(s.chunkSamples) samples")
                Text("Time per chunk: \(String(format: "%.3f", s.msPerChunk)) ms (budget 20 ms)")
                Text("Speed: \(fmt(s.speedFactor))x real time")
                    .bold()
                    .foregroundStyle(s.speedFactor > 1 ? .green : .red)
                Text("Sync: \(fmt(s.syncPercent))% of symbols")
                Text("SNR: \(fmt(Double(s.meanSnrDb))) dB")
                Text("End of Over frames: \(s.eooCount) (\(s.eooBits) bits saved)")
                // ADDED 2026-11-25 (feature C2)
                Text("Callsigns: \(s.callsigns.isEmpty ? "none" : s.callsigns.joined(separator: ", "))")
                    .bold()
                Text("Speech out: \(fmt(s.outputSeconds)) s")
                Text("Dropped samples: \(s.droppedSamples)")
                    .foregroundStyle(s.droppedSamples == 0 ? Color.primary : Color.red)

                Button {
                    playSpeech(path: s.outputPath)
                } label: {
                    Label("Play streamed speech", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .padding(.top, 6)
            } else {
                Text("Stream test failed: \(s.error)")
                    .foregroundStyle(.red)
            }
        }
        .font(.body.monospacedDigit())
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // ADDED 2026-11-27: TX-0 results card
    @ViewBuilder
    // CHANGED 2026-11-27 (TX-2a): optional title so the streaming test can reuse this card
    private func txResultsView(_ t: TxTestReport, title: String = "TX encoder test") -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            if t.ok {
                Text("Speech in: \(fmt(t.speechInSeconds)) s")
                Text("Encode took: \(fmt(t.encodeWallSeconds)) s (\(fmt(t.encodeSpeed))x real time)")
                    .bold()
                    .foregroundStyle(t.encodeSpeed > 1 ? .green : .red)
                Text("RADE out: \(fmt(t.modemSeconds)) s, \(t.modemFrames) modem frames + End of Over")
                Text("Callsign sent: \(t.callsignSent ? myCallsign.uppercased() : "none")")
                Divider()
                Text("Read back by our receiver:").font(.subheadline).bold()
                Text("Sync: \(fmt(t.loopback.syncPercent))% · SNR \(fmt(Double(t.loopback.meanSnrDb))) dB")
                Text("End of Over frames: \(t.loopback.eooCount)")
                Text("Callsign decoded: \(t.loopback.callsigns.isEmpty ? "none" : t.loopback.callsigns.joined(separator: ", "))")
                    .bold()
                    .foregroundStyle(t.loopback.callsigns.contains(myCallsign.uppercased()) ? .green : .orange)
                Text("Speech back: \(fmt(t.loopback.outputSeconds)) s")

                Button {
                    playSpeech(path: t.loopback.outputPath)
                } label: {
                    Label("Play speech read back from our RADE", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .padding(.top, 6)

                ShareLink(item: URL(fileURLWithPath: t.modemPath)) {
                    // Label("Share the RADE file (decode it in FreeDV on the Mac)", systemImage: "square.and.arrow.up")
                    Label("Share the RADE file (decode it in FreeDV on a computer)", systemImage: "square.and.arrow.up")   // CHANGED 2026-12-03 (Sal)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            } else {
                Text("TX test failed: \(t.error)")
                    .foregroundStyle(.red)
            }
        }
        .font(.body.monospacedDigit())
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - TX-1 (ADDED 2026-11-27): play the TX-0 RADE file into the radio

    private var txTestFileURL: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("tx_test_rade_8k.wav")
    }

    private var txPlayCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Text("TX-1: play RADE file to the radio").font(.headline)
            // Text("Sends the RADE file from the TX encoder test out over USB. DUMMY LOAD ONLY. Radio in USB (SSB) mode, SSB input = USB, VOX on.")
            // CHANGED 2026-12-03 (Sal): user-facing wording that fits any radio
            Text("Play a test signal to the radio").font(.headline)
            Text("Sends the RADE file from the TX encoder test out over USB. DUMMY LOAD ONLY. Radio in SSB mode, transmit audio from USB, VOX on.")
                .font(.footnote).foregroundStyle(.secondary)
            HStack {
                Text("TX level")
                Spacer()
                // CHANGED 2026-11-27: above +6 dB the soft limiter holds the peak at full scale
                Text(txLevelDb > 6 ? String(format: "%+.0f dB · full scale + limiting", txLevelDb)
                                   : String(format: "%+.0f dB · peak %.0f dBFS", txLevelDb, -6 + txLevelDb))
                    .monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: $txLevelDb, in: -12...Double(txTestMaxLevelDb), step: 1)
                .disabled(txPlayer != nil)
            if txPlayer == nil {
                // ADDED 2026-11-27 (TX-1 fix): steady 1 kHz tone through the same route, to prove keying
                Button {
                    startTone()
                } label: {
                    Label("Send 1 kHz test tone (10 s)", systemImage: "waveform.path")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.red)
                Button {
                    showTxChecklist = true
                } label: {
                    Label("Transmit the RADE file", systemImage: "antenna.radiowaves.left.and.right")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                .disabled(!FileManager.default.fileExists(atPath: txTestFileURL.path) || isTxTesting)
                if !FileManager.default.fileExists(atPath: txTestFileURL.path) {
                    Text("Run the TX encoder test first to make the file.")
                        .font(.caption).foregroundStyle(.orange)
                }
            } else {
                Button {
                    stopTxPlay(note: "Stopped by you.")
                } label: {
                    Label("STOP transmitting", systemImage: "stop.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
                TimelineView(.periodic(from: .now, by: 0.5)) { ctx in
                    Text(String(format: "On the air · %.0f s left", max(0, txPlayEnds.timeIntervalSince(ctx.date))))
                        .bold().foregroundStyle(.red)
                }
            }
            if !txPlayNote.isEmpty {
                Text(txPlayNote).font(.footnote)
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
        // Safety: never keep transmitting after leaving Diagnostics.
        .onDisappear {
            if txPlayer != nil { stopTxPlay(note: "Stopped (left Diagnostics).") }
        }
        .confirmationDialog("Ready to transmit?", isPresented: $showTxChecklist, titleVisibility: .visible) {
            Button("Dummy load on. Transmit", role: .destructive) { startTxPlay() }
            Button("Cancel", role: .cancel) {}
        } message: {
            // Text("Check: dummy load connected, radio in USB (SSB) mode, SSB input = USB, VOX on, low power (5 W or less), FreeDV Reporting off on the Mac.")
            // CHANGED 2026-12-03 (Sal)
            Text("Check: dummy load connected, radio in SSB mode, transmit audio from USB, VOX on, low power (5 W or less), and FreeDV Reporter off in any other app using your callsign.")
        }
    }

    private func startTxPlay() {
        txPlayNote = "Switching to the transmit route..."
        Task {
            let result = await startTxFilePlayback(url: txTestFileURL, levelDb: Float(txLevelDb))
            txPlayNote = result.message
            guard let tx = result.tx else { return }
            txPlayer = tx
            txPlayEnds = Date().addingTimeInterval(tx.seconds)
            // Auto-stop when the file is done (+0.5 s so the tail fully plays).
            try? await Task.sleep(for: .seconds(tx.seconds + 0.5))
            // if txPlayer != nil { stopTxPlay(note: "Done. Did FreeDV on the Mac sync and show W6SAL?") }
            // CHANGED 2026-12-03 (Sal): no hardcoded callsign, no Mac assumption
            if txPlayer != nil {
                let call = myCallsign.isEmpty ? "your callsign" : myCallsign.uppercased()
                stopTxPlay(note: "Done. A receiver listening on the same frequency should sync and show \(call).")
            }
        }
    }

    private func stopTxPlay(note: String) {
        if let tx = txPlayer { stopTxFilePlayback(tx) }
        txPlayer = nil
        txPlayNote = note
    }

    // ADDED 2026-11-27 (TX-1 fix): 10 s test tone (dummy load!)
    private func startTone() {
        txPlayNote = "Switching to the transmit route..."
        Task {
            let result = await startTxTestTone(seconds: 10)
            txPlayNote = result.message
            guard let tx = result.tx else { return }
            txPlayer = tx
            txPlayEnds = Date().addingTimeInterval(tx.seconds)
            try? await Task.sleep(for: .seconds(tx.seconds))
            // if txPlayer != nil { stopTxPlay(note: "Tone done. Did the QMX key solidly for the full 10 s?") }
            if txPlayer != nil { stopTxPlay(note: "Tone done. The radio should have stayed keyed for the full 10 s.") }   // CHANGED 2026-12-03 (Sal)
        }
    }

    // ADDED 2026-11-27 (TX-2a): runs the streaming encoder test on a background thread
    private func startTxStreamTest() {
        isTxStreaming = true
        txStreamReport = nil
        status = "Streaming speech through the live transmitter in mic-sized chunks..."
        let call = myCallsign.uppercased().trimmingCharacters(in: .whitespaces)
        Task {
            let t = await Task.detached(priority: .userInitiated) {
                runTxStreamTest(callsign: call)
            }.value
            txStreamReport = t
            isTxStreaming = false
            status = t.ok ? "Streaming encoder test done. It should match the TX encoder test."
                          : "Streaming encoder test failed; see the red line."
        }
    }

    // ADDED 2026-11-27: runs the TX-0 loopback on a background thread
    private func startTxTest() {
        isTxTesting = true
        txReport = nil
        status = "Encoding speech to RADE on the iPhone, then reading it back..."
        let call = myCallsign.uppercased().trimmingCharacters(in: .whitespaces)
        Task {
            let t = await Task.detached(priority: .userInitiated) {
                runTxLoopbackTest(callsign: call)
            }.value
            txReport = t
            isTxTesting = false
            status = t.ok ? "TX encoder test done. Play the read-back speech, or share the RADE file to FreeDV."
                          : "TX encoder test failed; see the red line."
        }
    }

    // ADDED 2026-11-24: runs the stream test on a background thread
    private func startStreamTest() {
        isStreaming = true
        streamReport = nil
        status = "Streaming the clip in 20 ms chunks..."
        Task {
            let s = await Task.detached(priority: .userInitiated) {
                streamBundledTestWav(chunk: 160)
            }.value
            streamReport = s
            isStreaming = false
            status = s.ok ? "Stream test done. Compare with the Decode card above."
                          : "Stream test failed; see the red line."
        }
    }

    // The results card.
    @ViewBuilder
    private func resultsView(_ r: DecodeReport) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if r.ok {
                Text("Audio in: \(fmt(r.inputSeconds)) s")
                Text("Decode took: \(fmt(r.wallSeconds)) s")
                Text("Speed: \(fmt(r.speedFactor))x real time")
                    .bold()
                    .foregroundStyle(r.speedFactor > 1 ? .green : .red)
                Text("Sync: \(fmt(r.syncPercent))% of symbols")
                Text("SNR: \(fmt(Double(r.snrDb))) dB")
                Text("End of Over frames: \(r.eooCount)")
                Text("Speech out: \(fmt(r.outputSeconds)) s")

                Button {
                    playSpeech(path: r.outputPath)
                } label: {
                    Label("Play decoded speech", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .padding(.top, 6)
            } else {
                Text("Decode failed: \(decodeErrorText(r.code))")
                    .foregroundStyle(.red)
            }
        }
        .font(.body.monospacedDigit())
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // Runs the C decode on a background thread so the screen stays responsive.
    private func startDecode() {
        isDecoding = true
        report = nil
        status = "Working..."
        Task {
            let r = await Task.detached(priority: .userInitiated) {
                decodeBundledTestWav()
            }.value
            report = r
            isDecoding = false
            status = r.ok ? "Done. Unplug the radio before you press Play."
                          : "Something went wrong; see the red line above."
        }
    }

    // Plays the 16 kHz speech WAV, but only if the output is NOT a radio.
    private func playSpeech(path: String) {
        let check = speechOutputCheck()
        guard check.ok else {
            status = "Not playing: output is \(check.name). Unplug the radio first (speech could key its VOX)."
            return
        }
        // CHANGED 2026-11-25 (D8): session setup runs on audioSessionQueue (Hang Risk fix); same calls.
        Task {
            let sessionError: String? = await onAudioSessionQueue {
                do {
                    try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
                    try AVAudioSession.sharedInstance().setActive(true)
                    return nil
                } catch {
                    return error.localizedDescription
                }
            }
            if let sessionError {
                status = "Playback error: \(sessionError)"
                return
            }
            do {
                let p = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
                p.play()
                player = p
                status = "Playing on \(check.name)."
            } catch {
                status = "Playback error: \(error.localizedDescription)"
            }
        }
    }

    private func fmt(_ x: Double) -> String { String(format: "%.1f", x) }
}

#Preview {
    DecodeTestView()
}
