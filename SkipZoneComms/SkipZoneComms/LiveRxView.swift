//
//  LiveRxView.swift
//  SkipZone Comms: Live RX screen (Phase 1 step 3).
//  Choose headphones → Start → watch sync/SNR/level → hear RADE in your AirPods.
//  Created 2026-11-24 by Claude for Sal Mancuso (W6SAL).
//

import SwiftUI
import AVKit
import AVFoundation
import UIKit   // ADDED 2026-11-24: UIApplication.isIdleTimerDisabled (keep screen awake)

struct LiveRxView: View {
    @State private var live: LiveRx? = nil
    @State private var status = LiveStatus()
    @State private var routeText = ""
    @State private var speechAllowed = false
    @State private var isStarting = false
    @State private var message = "Plug in the radio, choose your headphones, then tap Start."

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Live RX")
                    .font(.largeTitle).bold()
                Text(routeText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                // Apple's route picker: the only way AirPods win while a radio is plugged in.
                HStack(spacing: 12) {
                    RoutePickerButton()
                        .frame(width: 44, height: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Choose headphones").font(.headline)
                        Text(speechAllowed ? "Speech will play here."
                                           : "Pick your AirPods. Speech stays muted while the output is the radio.")
                            .font(.footnote)
                            .foregroundStyle(speechAllowed ? .green : .orange)
                    }
                }

                Button {
                    toggleLive()
                } label: {
                    Label(live == nil ? (isStarting ? "Starting..." : "Start receiving") : "Stop",
                          systemImage: live == nil ? "play.circle.fill" : "stop.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(live == nil ? .blue : .red)
                .disabled(isStarting)

                statusCard

                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .onAppear {
            prepareSessionForPicker()
            refresh()
        }
        .onDisappear {
            // Leaving the tab stops receive, so the Tests tab can't fight over the audio session.
            if let l = live {
                stopLiveRx(l)
                live = nil
                message = "Stopped (left the Live RX tab)."
            }
            UIApplication.shared.isIdleTimerDisabled = false   // ADDED 2026-11-24: allow auto-lock again
        }
        .task {
            while !Task.isCancelled {           // screen refresh, 4 times a second
                refresh()
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle()
                    .fill(status.sync ? Color.green : Color.gray)
                    .frame(width: 14, height: 14)
                Text(status.sync ? "SYNC" : (status.running ? "Searching..." : "Idle"))
                    .bold()
            }
            Text("Input level: \(f1(status.inputDbfs)) dBFS")
            Text("SNR: \(status.sync ? f1(status.snrDb) + " dB" : "--")")
            Text("Freq offset: \(status.sync ? f1(status.freqOffsetHz) + " Hz" : "--")")
            Text("Sync: \(f1(status.syncPercent))% of symbols")
            Text("End of Over frames: \(status.eooCount)")
            Text("Speech: \(f1(status.speechSeconds)) s of \(f1(status.inSeconds)) s received")
            if status.dropped > 0 {
                Text("Dropped samples: \(status.dropped)").foregroundStyle(.red)
            }
            Text("Level guide: about -47 dBFS is live 40 m band noise; below -80 means little or no audio from the radio.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .font(.body.monospacedDigit())
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func toggleLive() {
        if let l = live {
            stopLiveRx(l)
            live = nil
            message = "Stopped."
            UIApplication.shared.isIdleTimerDisabled = false   // ADDED 2026-11-24: allow auto-lock again
            return
        }
        isStarting = true
        Task {
            let result = await startLiveRx()
            live = result.live
            message = result.message
            isStarting = false
            // ADDED 2026-11-24: keep the screen awake while receiving (iOS pauses the app when it locks)
            UIApplication.shared.isIdleTimerDisabled = (result.live != nil)
        }
    }

    private func refresh() {
        status = readLiveStatus()
        routeText = currentRouteText()
        let check = speechOutputCheck()
        speechAllowed = check.ok
        if let l = live {
            l.player.volume = check.ok ? 1 : 0          // re-check every refresh (route can change)
            if !l.engine.isRunning {
                message = "The audio route changed and the engine stopped. Tap Stop, then Start."
            }
        }
    }

    private func f1(_ x: Float) -> String { String(format: "%.1f", Double(x)) }
    private func f1(_ x: Double) -> String { String(format: "%.1f", x) }
}

/// Apple's audio route picker (same as the Route Probe's).
struct RoutePickerButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let view = AVRoutePickerView()
        view.prioritizesVideoDevices = false
        return view
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

#Preview {
    LiveRxView()
}
