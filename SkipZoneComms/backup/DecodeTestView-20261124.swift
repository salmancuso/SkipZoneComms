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

    var body: some View {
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
            .disabled(isDecoding)

            if isDecoding {
                ProgressView()
            }

            if let r = report {
                resultsView(r)
            }

            Text(status)
                .font(.footnote)
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding()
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
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            let p = try AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
            p.play()
            player = p
            status = "Playing on \(check.name)."
        } catch {
            status = "Playback error: \(error.localizedDescription)"
        }
    }

    private func fmt(_ x: Double) -> String { String(format: "%.1f", x) }
}

#Preview {
    DecodeTestView()
}
