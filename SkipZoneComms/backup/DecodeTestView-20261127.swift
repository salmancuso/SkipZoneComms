//
//  DecodeTestView.swift
//  SkipZone Comms: screen for the Phase 0 decode test.
//  Decode button → background decode → results → Play.
//  Created 2026-11-24 by Claude for Sal Mancuso (W6SAL).
//

import SwiftUI
import AVFoundation

struct DecodeTestView: View {
    @State private var report: DecodeReport? = nil
    @State private var isDecoding = false
    @State private var player: AVAudioPlayer? = nil   // Apple's player; we only hold it
    @State private var status = "Decodes a 60 s off-air RADE recording on this device."
    // ADDED 2026-11-24: Phase 1 step 2 stream test
    @State private var streamReport: StreamReport? = nil
    @State private var isStreaming = false

    var body: some View {
        ScrollView {   // ADDED 2026-11-24: two result cards need scrolling
        VStack(alignment: .leading, spacing: 16) {
            Text("SkipZone Comms")
                .font(.largeTitle).bold()
            Text("Decode test (Phase 0)")
                .font(.headline)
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

            Text(status)
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding()
        }   // ScrollView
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
