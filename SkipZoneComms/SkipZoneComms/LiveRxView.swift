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
import CoreGraphics   // ADDED 2026-11-25 (feature B): CGImage for the waterfall
import Synchronization   // ADDED 2026-12-07: Atomic (keepWaterfallOnNextStart)

struct LiveRxView: View {
    @State private var live: LiveRx? = nil
    @State private var status = LiveStatus()
    @State private var routeText = ""
    @State private var speechAllowed = false
    @State private var outputName = ""                       // ADDED 2026-11-25 (D4c)
    @State private var outputIcon = "speaker.wave.2.fill"    // ADDED 2026-11-25 (D4c)
    @State private var isStarting = false
    // @State private var message = "Plug in the radio, choose your headphones, then tap Start."
    @State private var message = "Plug in the radio, choose your headphones, then tap Start receiving."   // CHANGED 2026-12-03 (Sal): matches the button

    // ADDED 2026-11-25: audio settings, remembered between launches (dB).
    @AppStorage("inputTrimDb") private var inputTrimDb: Double = 0
    @AppStorage("speechVolumeDb") private var speechVolumeDb: Double = 0
    @AppStorage("eqBassDb") private var eqBassDb: Double = 0
    @AppStorage("eqMidDb") private var eqMidDb: Double = 0
    @AppStorage("eqTrebleDb") private var eqTrebleDb: Double = 0
    @AppStorage(kTimeShowUTC) private var timeShowUTC = false   // ADDED 2026-11-25 (D2)
    @AppStorage(kUnitsMetric) private var unitsMetric = false   // ADDED 2026-11-25 (D4b)
    @AppStorage("stationGrid") private var myGrid = ""          // ADDED 2026-11-25 (D4b): for distance
    @AppStorage("stationCallsign") private var myCallsign = ""  // ADDED 2026-11-25 (D5): ID line on the PTT button
    @State private var logTarget: ContactEditTarget? = nil      // ADDED 2026-11-25 (D6a): log sheet
    @State private var infoTarget: CallsignInfoTarget? = nil    // ADDED 2026-11-25 (D7b): callsign sheet
    // ADDED 2026-11-27 (TX-2b): live transmit
    @State private var txLive: LiveTx? = nil
    @State private var pttState: PTTState = .idle
    // ADDED 2026-12-07 (Sal): radio power-cycled / reconnected and iOS moved the audio to it
    @State private var lastSpeechOK: Bool? = nil       // nil until the first refresh (no false alarm at launch)
    @State private var radioTookOver = false           // shows the orange "pick your headphones" banner
    @State private var takeoverResetTried = false      // one automatic session reset per takeover
    @State private var lastTxEnd = Date.distantPast    // ignore the brief radio route right after an over
    @State private var pttHeld = false
    @State private var txStartTime = Date.distantPast
    @State private var resumeRxAfterTx = false
    @State private var showTxReminder = false
    @State private var txReminderShown = false                  // once per app session
    // @AppStorage(kTxLevelDb) private var txLevelDb: Double = 0
    @AppStorage(kTxLevelDb) private var txLevelDb: Double = 5   // CHANGED 2026-12-07 (Sal): default +5 dB
    @AppStorage(kLicenseMode) private var licenseMode = ""
    @AppStorage(kPttTapToggle) private var pttTapToggle = false   // ADDED 2026-12-03 (Sal): tap to talk
    @State private var micMeter: (inDb: Float, outDb: Float, peakDb: Float, gainDb: Float) = (-100, -100, -100, 0)   // ADDED 2026-11-29
    @AppStorage("commsDetailsOpen") private var detailsOpen = false   // ADDED 2026-11-25 (D4d)
    @AppStorage("commsAudioOpen") private var audioOpen = false       // ADDED 2026-11-25 (D4d)

    // ADDED 2026-11-25 (feature A): tuning warning. Counts 250 ms refresh ticks where the
    // receiver is in sync but reports a large frequency offset; warns after ~2 s.
    @State private var offTuneTicks = 0
    @State private var waterfallImage: CGImage? = nil   // ADDED 2026-11-25 (feature B)
    @State private var lastRxReport = Date.distantPast  // ADDED 2026-11-25 (feature C1)
    private let offTuneLimitHz: Float = 30      // a well-matched pair read 0.2 Hz; the 700 Hz mismatch read -58.8 Hz
    private let offTuneTicksToWarn = 8          // 8 x 250 ms = 2 s

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("SkipZone Comms")   // CHANGED 2026-11-25 (Sal): was "COMMS" (D3), before that "Live RX"
                    // .font(.largeTitle).bold()
                    .font(.title2.bold())   // CHANGED 2026-12-03 (Sal, polish #1): smaller title, more room for live status

                // ADDED 2026-11-25 (D4b): Last heard card + frequency tile (CommsCards.swift)
                // MOVED 2026-11-25 (D5 layout, Sal): Last heard now sits below the PTT button.
                // CHANGED 2026-11-25 (D4c): frequency + headphones tiles side by side (was FrequencyTile() alone)
                HStack(alignment: .top, spacing: 10) {
                    FrequencyTile()
                    // HeadphonesTile(name: outputName, ok: speechAllowed, icon: outputIcon)
                    HeadphonesTile(name: outputName, ok: speechAllowed, icon: outputIcon,
                                   transmitting: pttState != .idle)   // CHANGED 2026-12-09 (Sal)
                }
                .fixedSize(horizontal: false, vertical: true)

                // ADDED 2026-12-07 (Sal): one tap to get the headphones back after the radio takes over
                if radioTookOver {
                    // Button {
                    //     openRoutePicker()
                    // } label: {
                    //     Label("The radio took over the audio. Tap to pick your headphones.", systemImage: "headphones")
                    //         .font(.subheadline.bold())
                    //         .foregroundStyle(.orange)
                    //         .frame(maxWidth: .infinity, alignment: .leading)
                    //         .padding(12)
                    //         .background(RoundedRectangle(cornerRadius: 12).fill(Color.orange.opacity(0.18)))
                    // }
                    // .buttonStyle(.plain)
                    // CHANGED 2026-12-07 (Sal): solid orange and gently throbbing so it can't be missed
                    RadioTakeoverBanner { openRoutePicker() }
                }

                // MOVED 2026-11-25 (D4d) into the Details section (the headphones tile shows the output now):
                // Text(routeText)
                //     .font(.footnote)
                //     .foregroundStyle(.secondary)

                // Apple's route picker: the only way AirPods win while a radio is plugged in.
                // MOVED 2026-11-25 (D4c) into HeadphonesTile (tap the tile). Old block kept for reference:
                // HStack(spacing: 12) {
                //     RoutePickerButton()
                //         .frame(width: 44, height: 44)
                //     VStack(alignment: .leading, spacing: 2) {
                //         Text("Choose headphones").font(.headline)
                //         Text(speechAllowed ? "Speech will play here."
                //                            : "Pick your AirPods. Speech stays muted while the output is the radio.")
                //             .font(.footnote)
                //             .foregroundStyle(speechAllowed ? .green : .orange)
                //     }
                // }

                Button {
                    toggleLive()
                } label: {
                    Label(live == nil ? (isStarting ? "Starting..." : "Start receiving") : "Stop",
                          systemImage: live == nil ? "play.circle.fill" : "stop.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(live == nil ? .blue : .red)
                // .disabled(isStarting)
                .disabled(isStarting || pttState != .idle)   // CHANGED 2026-12-09 (Sal): greyed out during an over

                // ADDED 2026-12-03 (Sal, polish #1): "is it working?" right under Start/Stop, above the fold
                statusPill

                // WaterfallView(image: waterfallImage)   // ADDED 2026-11-25 (feature B); replaced by D1 below
                LiveWaterfallView()   // CHANGED 2026-11-25 (D1): smooth redraw, ~20 checks a second

                // ADDED 2026-11-25 (D5): PTT button, disabled until transmit (Phase 2)
                // PTTButton(callsign: myCallsign, enabled: false)   // D5 placeholder
                // CHANGED 2026-11-27 (TX-2b): live PTT
                PTTButton(callsign: myCallsign, enabled: pttEnabled, state: pttState,
                          disabledReason: pttDisabledReason,
                          onPress: { down in down ? pttDown() : pttUp() },
                          tapToggle: pttTapToggle)   // ADDED 2026-12-03 (Sal): tap to talk

                // ADDED 2026-11-29: mic level readout while transmitting
                if pttState == .transmitting {
                    micLevelView
                }

                // MOVED here 2026-11-25 (Sal): order is now tiles → Start/Stop → waterfall → PTT → Last heard
                LastHeardCard(callsign: status.lastCallsign, snrDb: status.lastCallsignSnrDb,
                              time: status.lastCallsignTime, myGrid: myGrid,
                              timeShowUTC: timeShowUTC, unitsMetric: unitsMetric,
                              onLog: {   // ADDED 2026-11-25 (D6a): LOG button opens a pre-filled contact
                                  logTarget = ContactEditTarget(
                                      contact: makeContactDraft(callsign: status.lastCallsign,
                                                                snrDb: status.lastCallsignSnrDb,
                                                                time: status.lastCallsignTime),
                                      isNew: true)
                              },
                              onTap: {   // ADDED 2026-11-25 (D7b): callsign details sheet
                                  infoTarget = CallsignInfoTarget(callsign: status.lastCallsign,
                                                                  snrDb: status.lastCallsignSnrDb,
                                                                  time: status.lastCallsignTime)
                              })

                // CHANGED 2026-11-25 (D4d): was `statusCard` and `audioCard` (both kept below, unused).
                // statusStrip   // MOVED 2026-12-03 (Sal, polish #1): now statusPill under Start/Stop (statusStrip kept below, unused)
                detailsSection
                audioSection

                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
            // REVERTED 2026-12-09 (Sal): "I prefer to use the entire screen." The centered 720 pt
            // column looked haphazard on iPad. Kept commented for reference:
            // .frame(maxWidth: 720)
            // .frame(maxWidth: .infinity)
        }
        .onAppear {
            // ADDED 2026-11-25 (D4a): pick up the shared receiver (it may have been stopped by Diagnostics).
            if live != nil && activeLiveRx == nil {
                live = nil
                message = "Stopped (Diagnostics needed the audio)."
            }
            if live == nil { prepareSessionForPicker() }   // CHANGED (D4a): don't touch the session mid-receive
            setInputTrim(db: Float(inputTrimDb))   // ADDED 2026-11-25
            refresh()
        }
        // ADDED 2026-11-25: apply audio settings the moment a slider moves.
        .onChange(of: inputTrimDb) { setInputTrim(db: Float(inputTrimDb)) }
        .onChange(of: speechVolumeDb) { applySpeechSettings() }
        .onChange(of: eqBassDb) { applySpeechSettings() }
        .onChange(of: eqMidDb) { applySpeechSettings() }
        .onChange(of: eqTrebleDb) { applySpeechSettings() }
        // CHANGED 2026-11-25 (D4a): leaving the tab no longer stops receive. Old code kept for reference:
        //   if let l = live { stopLiveRx(l); live = nil; message = "Stopped (left the Live RX tab)." }
        //   UIApplication.shared.isIdleTimerDisabled = false
        // Safety mute + Reporter reports now run in LiveRxBackground.swift on every tab.
        // ADDED 2026-11-25 (D6a): "Log contact" form from the Last heard card's LOG button
        // ADDED 2026-11-27 (TX-2b): first PTT press each session
        .alert("Quiet the iPhone first", isPresented: $showTxReminder) {
            Button("Done, let me transmit") { txReminderShown = true }
            Button("Cancel", role: .cancel) {}
        } message: {
            // Text("Silent mode on, Do Not Disturb on, keyboard clicks off. Anything the iPhone plays can go out over the air. Then press and hold again.")
            // CHANGED 2026-12-03 (Sal): wording follows hold / tap mode
            // Text("Silent mode on, Do Not Disturb on, keyboard clicks off. Anything the iPhone plays can go out over the air. Then \(pttTapToggle ? "tap" : "press and hold") again.")
            // CHANGED 2026-12-07 (Sal): mic reminder right when it matters
            Text("Silent mode on, Do Not Disturb on, keyboard clicks off. Anything the iPhone plays can go out over the air. Hold the iPhone close to your mouth; headphones are for listening only. Then \(pttTapToggle ? "tap" : "press and hold") again.")
        }
        // ADDED 2026-11-27 (TX-2b): never keep transmitting after leaving COMMS
        .onDisappear {
            if pttState == .transmitting { pttUp(reason: "Stopped (left COMMS). Over sent.") }
        }
        .sheet(item: $logTarget) { t in
            ContactEditView(contact: t.contact, isNew: t.isNew, onSaved: {})
        }
        // ADDED 2026-11-25 (D7b): callsign details + look up each newly decoded callsign
        .sheet(item: $infoTarget) { t in
            CallsignInfoView(target: t)
        }
        .onChange(of: status.lastCallsign) { _, newCall in
            guard !newCall.isEmpty else { return }
            Task { await lookupCallsign(newCall) }
        }
        .task {
            while !Task.isCancelled {           // screen refresh, 4 times a second
                refresh()
                try? await Task.sleep(for: .milliseconds(250))
            }
        }
    }

    // MARK: - D4d sections (ADDED 2026-11-25): status strip always visible; Details and Audio collapse.

    /// ADDED 2026-12-03 (Sal, polish #1): compact status under Start/Stop. Same data as statusStrip:
    /// dot + SYNC / Searching... / Idle, SNR when in sync, input level on the right, tuning warning below.
    private var statusPill: some View {
        VStack(alignment: .leading, spacing: 6) {
            // ADDED 2026-12-09 (Sal): during an over the receiver is paused; say "Transmitting" in red, not "Idle"
            if pttState != .idle {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 12, height: 12)
                    Text("Transmitting")
                        .font(.subheadline.bold())
                        .foregroundStyle(.red)
                    Spacer(minLength: 6)
                    Text("Receive resumes when you stop")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            } else {
            HStack(spacing: 8) {
                Circle()
                    .fill(status.sync ? Color.green : (status.running ? Color.orange : Color.gray))
                    .frame(width: 12, height: 12)
                Text(status.sync ? "SYNC" : (status.running ? "Searching..." : "Idle"))
                    .font(.subheadline.bold())
                if status.sync {
                    Text("SNR \(f1(status.snrDb)) dB")
                        .font(.subheadline.monospacedDigit())
                }
                Spacer(minLength: 6)
                if status.running {
                    Text("In \(f1(status.inputDbfs)) dBFS\(levelHint)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(levelColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            }   // ADDED 2026-12-09: end of the "Transmitting" / normal status branch
            if offTuneTicks >= offTuneTicksToWarn && pttState == .idle {   // CHANGED 2026-12-09: hidden during an over
                VStack(alignment: .leading, spacing: 2) {
                    Label("Tuning looks off (receiver reads \(Int(status.freqOffsetHz.rounded())) Hz)",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline.bold())
                    Text("Both radios must show the same frequency and sideband (USB/LSB). Good SNR with robotic, garbled speech usually means a frequency mismatch.")
                        .font(.caption)
                }
                .foregroundStyle(.orange)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var statusStrip: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle()
                    .fill(status.sync ? Color.green : Color.gray)
                    .frame(width: 14, height: 14)
                Text(status.sync ? "SYNC" : (status.running ? "Searching..." : "Idle"))
                    .bold()
                if status.sync {
                    Text("SNR \(f1(status.snrDb)) dB").monospacedDigit()
                }
                Spacer()
            }
            Text("Input level: \(f1(status.inputDbfs)) dBFS\(levelHint)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(levelColor)
            // Tuning warning stays visible (feature A), new wording per D4d.
            if offTuneTicks >= offTuneTicksToWarn {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Tuning looks off (receiver reads \(Int(status.freqOffsetHz.rounded())) Hz)",
                          systemImage: "exclamationmark.triangle.fill")
                        .bold()
                    Text("Both radios must show the same frequency and sideband (USB/LSB). Good SNR with robotic, garbled speech usually means a frequency mismatch.")
                        .font(.caption)
                }
                .foregroundStyle(.orange)
                .padding(.top, 2)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var detailsSection: some View {
        DisclosureGroup(isExpanded: $detailsOpen) {
            VStack(alignment: .leading, spacing: 6) {
                Text(routeText).font(.footnote).foregroundStyle(.secondary)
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
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 6)
        } label: {
            HStack {
                Text("Details").font(.headline).foregroundStyle(.primary)
                Spacer()
                Text(status.sync ? "\(f1(status.freqOffsetHz)) Hz" : "--")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var audioSection: some View {
        DisclosureGroup(isExpanded: $audioOpen) {
            VStack(alignment: .leading, spacing: 10) {
                presetMenu
                sliderRow("Radio input", value: $inputTrimDb, range: -12...24,
                          note: "Fixes a too-quiet or too-hot radio. Doesn't improve weak-signal copy.")
                sliderRow("Speech volume", value: $speechVolumeDb, range: 0...18, note: nil)
                sliderRow("Bass", value: $eqBassDb, range: -12...12, note: nil)
                sliderRow("Mid", value: $eqMidDb, range: -12...12, note: nil)
                sliderRow("Treble", value: $eqTrebleDb, range: -12...12, note: nil)
                Button("Reset audio to flat") {
                    inputTrimDb = 0
                    speechVolumeDb = 0
                    eqBassDb = 0
                    eqMidDb = 0
                    eqTrebleDb = 0
                }
                .font(.footnote)
            }
            .padding(.top, 6)
        } label: {
            HStack {
                Text("Audio").font(.headline).foregroundStyle(.primary)
                Spacer()
                Text(currentPresetName)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var currentPresetName: String {
        matchingPreset(bassDb: eqBassDb, midDb: eqMidDb, trebleDb: eqTrebleDb, volumeDb: speechVolumeDb)?.name ?? "Custom"
    }

    /// Presets as a drop-down (replaces the row of buttons in presetPicker, which is kept below).
    private var presetMenu: some View {
        let current = matchingPreset(bassDb: eqBassDb, midDb: eqMidDb,
                                     trebleDb: eqTrebleDb, volumeDb: speechVolumeDb)
        return VStack(alignment: .leading, spacing: 4) {
            Menu {
                ForEach(audioPresets) { preset in
                    Button {
                        applyPreset(preset)
                    } label: {
                        if preset.id == current?.id {
                            Label(preset.name, systemImage: "checkmark")
                        } else {
                            Text(preset.name)
                        }
                    }
                }
            } label: {
                HStack {
                    Text("Preset").foregroundStyle(.primary)
                    Spacer()
                    Text(current?.name ?? "Custom").bold()
                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.15)))
            }
            if let current {
                Text(current.useFor).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Pre-D4d cards (no longer shown; kept for reference)

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle()
                    .fill(status.sync ? Color.green : Color.gray)
                    .frame(width: 14, height: 14)
                Text(status.sync ? "SYNC" : (status.running ? "Searching..." : "Idle"))
                    .bold()
            }
            // CHANGED 2026-11-25: color the level (red = too hot, orange = very quiet).
            Text("Input level: \(f1(status.inputDbfs)) dBFS\(levelHint)")
                .foregroundStyle(levelColor)
            Text("SNR: \(status.sync ? f1(status.snrDb) + " dB" : "--")")
            Text("Freq offset: \(status.sync ? f1(status.freqOffsetHz) + " Hz" : "--")")
            Text("Sync: \(f1(status.syncPercent))% of symbols")
            Text("End of Over frames: \(status.eooCount)")
            // ADDED 2026-11-25 (feature C2). MOVED 2026-11-25 (D4b) to LastHeardCard at the top; kept for reference:
            // if !status.lastCallsign.isEmpty {
            //     Text("Last heard: \(status.lastCallsign) · SNR \(f1(status.lastCallsignSnrDb)) dB\(heardTimeText)")
            //         .bold()
            //         .foregroundStyle(.blue)
            // }
            Text("Speech: \(f1(status.speechSeconds)) s of \(f1(status.inSeconds)) s received")
            if status.dropped > 0 {
                Text("Dropped samples: \(status.dropped)").foregroundStyle(.red)
            }
            // ADDED 2026-11-25 (feature A): tuning warning
            if offTuneTicks >= offTuneTicksToWarn {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Check tuning: off by about \(Int(status.freqOffsetHz.rounded())) Hz",
                          systemImage: "exclamationmark.triangle.fill")
                        .bold()
                    Text("Both radios must show the same frequency and sideband (USB/LSB). Good SNR with robotic, garbled speech usually means a frequency mismatch.")
                        .font(.caption)
                }
                .foregroundStyle(.orange)
                .padding(.vertical, 4)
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

    // ADDED 2026-11-25: input trim + speech EQ/volume controls.
    private var audioCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Audio").font(.headline)

            presetPicker   // ADDED 2026-11-25: one-tap presets

            sliderRow("Radio input", value: $inputTrimDb, range: -12...24,
                      note: "Fixes a too-quiet or too-hot radio. Doesn't improve weak-signal copy.")
            sliderRow("Speech volume", value: $speechVolumeDb, range: 0...18, note: nil)
            sliderRow("Bass", value: $eqBassDb, range: -12...12, note: nil)
            sliderRow("Mid", value: $eqMidDb, range: -12...12, note: nil)
            sliderRow("Treble", value: $eqTrebleDb, range: -12...12, note: nil)

            Button("Reset audio to flat") {
                inputTrimDb = 0
                speechVolumeDb = 0
                eqBassDb = 0
                eqMidDb = 0
                eqTrebleDb = 0
            }
            .font(.footnote)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    // ADDED 2026-11-25: preset buttons. The highlighted one matches the sliders; otherwise "Custom".
    private var presetPicker: some View {
        let current = matchingPreset(bassDb: eqBassDb, midDb: eqMidDb,
                                     trebleDb: eqTrebleDb, volumeDb: speechVolumeDb)
        return VStack(alignment: .leading, spacing: 6) {
            Text("Preset: \(current?.name ?? "Custom")")
                .font(.subheadline).bold()
            if let current {
                Text(current.useFor).font(.caption).foregroundStyle(.secondary)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(audioPresets) { preset in
                        Button(preset.name) {
                            applyPreset(preset)
                        }
                        .buttonStyle(.bordered)
                        .tint(preset.id == current?.id ? .blue : .gray)
                    }
                }
            }
        }
    }

    private func applyPreset(_ preset: AudioPreset) {
        // Setting these fires the onChange handlers, which update the running EQ.
        eqBassDb = preset.bassDb
        eqMidDb = preset.midDb
        eqTrebleDb = preset.trebleDb
        speechVolumeDb = preset.volumeDb
    }

    private func sliderRow(_ title: String, value: Binding<Double>,
                           range: ClosedRange<Double>, note: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: "%+.0f dB", value.wrappedValue))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: 1)
            if let note {
                Text(note).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func applySpeechSettings() {
        guard let l = live else { return }
        applySpeechAudio(l, bassDb: Float(eqBassDb), midDb: Float(eqMidDb),
                         trebleDb: Float(eqTrebleDb), volumeDb: Float(speechVolumeDb))
    }

    // ADDED 2026-11-25 (feature C2): " · 12:05" after the last-heard callsign
    private var heardTimeText: String {
        guard let t = status.lastCallsignTime else { return "" }
        // return " · " + t.formatted(date: .omitted, time: .shortened)   // before D2
        return " · " + formatClock(t, utc: timeShowUTC)   // CHANGED 2026-11-25 (D2): honors Local/UTC
    }

    // Rough guide: near 0 dBFS risks clipping; below -70 dBFS the radio is barely sending audio.
    private var levelColor: Color {
        guard status.running else { return .primary }
        if status.inputDbfs > -6 { return .red }
        if status.inputDbfs < -70 { return .orange }
        return .primary
    }

    private var levelHint: String {
        guard status.running else { return "" }
        if status.inputDbfs > -6 { return " (too hot)" }
        if status.inputDbfs < -70 { return " (very quiet)" }
        return ""
    }

    private func toggleLive() {
        if let l = live {
            stopLiveRx(l)
            live = nil
            activeLiveRx = nil   // ADDED 2026-11-25 (D4a)
            message = "Stopped."
            UIApplication.shared.isIdleTimerDisabled = false   // ADDED 2026-11-24: allow auto-lock again
            return
        }
        isStarting = true
        offTuneTicks = 0   // ADDED 2026-11-25 (feature A)
        Task {
            let result = await startLiveRx()
            live = result.live
            activeLiveRx = result.live   // ADDED 2026-11-25 (D4a): share with the background loop
            message = result.message
            isStarting = false
            // ADDED 2026-11-24: keep the screen awake while receiving (iOS pauses the app when it locks)
            UIApplication.shared.isIdleTimerDisabled = (result.live != nil)
            applySpeechSettings()   // ADDED 2026-11-25: restore saved EQ/volume on the new engine
        }
    }

    // MARK: - TX-2b live PTT (ADDED 2026-11-27)

    private var pttEnabled: Bool {
        looksLikeCallsign(myCallsign) && !licenseMode.isEmpty && !isStarting
    }

    private var pttDisabledReason: String {
        if !looksLikeCallsign(myCallsign) { return "Set your callsign in Settings to transmit" }
        if licenseMode.isEmpty { return "Finish setup (Settings > Run setup again) to transmit" }
        return "Starting receive..."
    }

    private func pttDown() {
        pttHeld = true
        guard pttState == .idle else { return }
        guard txReminderShown else {
            pttHeld = false
            showTxReminder = true
            return
        }
        pttState = .starting
        resumeRxAfterTx = (live != nil)
        if let l = live {                       // one RADE context: close the receiver first
            stopLiveRx(l)
            live = nil
            activeLiveRx = nil
        }
        let call = myCallsign.uppercased().trimmingCharacters(in: .whitespaces)
        Task {
            let r = await startLiveTx(callsign: call, levelDb: Float(txLevelDb))
            message = r.message
            guard let t = r.tx else {
                pttState = .idle
                await resumeReceiveAfterTx()
                return
            }
            txLive = t
            txStartTime = Date()
            pttState = .transmitting
            reporterSetTransmitting(true)       // "Transmitting" on qso.freedv.org
            if !pttHeld { pttUp() }             // released while it was keying up
        }
    }

    private func pttUp(reason: String = "") {
        pttHeld = false
        guard pttState == .transmitting, let t = txLive else { return }
        pttState = .ending
        txLive = nil
        Task {
            await endLiveTx(t)                  // End of Over with callsign + 1 s tail, played out
            lastTxEnd = Date()                  // ADDED 2026-12-07: grace period for the takeover check
            reporterSetTransmitting(false)
            // message = reason.isEmpty ? "Over sent with \(myCallsign.uppercased()). Back to receive." : reason
            // CHANGED 2026-12-03 (Sal): only say "Back to receive." when receive actually comes back on
            let backToRx = resumeRxAfterTx ? " Back to receive." : ""
            message = reason.isEmpty ? "Over sent with \(myCallsign.uppercased()).\(backToRx)" : reason
            pttState = .idle
            await resumeReceiveAfterTx()
        }
    }

    private func resumeReceiveAfterTx() async {
        await onAudioSessionQueue { prepareSessionForPickerBlocking() }   // back to the RX-friendly session
        UIApplication.shared.isIdleTimerDisabled = false
        if resumeRxAfterTx {
            resumeRxAfterTx = false
            keepWaterfallOnNextStart.store(true, ordering: .relaxed)   // ADDED 2026-12-07 (Sal): keep the waterfall history
            toggleLive()                        // receive was on before PTT: turn it back on
        }
    }

    // ADDED 2026-11-29: mic readout. Bar covers -40..0 dBFS; green band is the AGC target zone.
    private var micLevelView: some View {
        let out = micMeter.outDb
        let frac = CGFloat(max(0, min(1, (out + 40) / 40)))
        let color: Color = micMeter.peakDb > -1 ? .red : (out > -26 && out < -12 ? .green : .orange)
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Mic").bold()
                Spacer()
                Text(String(format: "in %.0f → out %.0f dBFS · AGC %+.0f dB", micMeter.inDb, out, micMeter.gainDb))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.2))
                    Capsule().fill(color).frame(width: geo.size.width * frac)
                }
            }
            .frame(height: 8)
        }
        .padding(.horizontal, 4)
    }

    private func refresh() {
        // ADDED 2026-11-29: mic readout while transmitting
        if pttState == .transmitting { micMeter = readMicMeter() }
        // ADDED 2026-11-27 (TX-2b): 2-minute transmit timeout
        if pttState == .transmitting && Date().timeIntervalSince(txStartTime) > txTimeoutSeconds {
            pttUp(reason: "Transmit timed out after 2 minutes. Over sent.")
        }
        status = readLiveStatus()
        // waterfallImage = makeWaterfallImage(readWaterfallRows())   // ADDED 2026-11-25 (feature B); D1: LiveWaterfallView draws itself now
        // ADDED 2026-11-25 (feature C1): like FreeDV, a receive report every 10 s while in sync
        // (callsign "" until C2 decodes real callsigns). Dropped automatically if reporting is off.
        // MOVED 2026-11-25 (D4a) to liveRxBackgroundTick() so it keeps going on other tabs:
        // if status.running && status.sync && Date().timeIntervalSince(lastRxReport) >= 10 {
        //     reporterSendReceive(callsign: "", snr: Int(status.snrDb.rounded()))
        //     lastRxReport = Date()
        // }
        // ADDED 2026-11-25 (feature A): track sustained large offsets while in sync.
        if status.running && status.sync && abs(status.freqOffsetHz) > offTuneLimitHz {
            offTuneTicks += 1
        } else if status.running && status.sync {
            offTuneTicks = 0                       // in sync and well tuned: clear the warning
        }                                          // not in sync: keep the last verdict until sync returns
        routeText = currentRouteText()
        let check = speechOutputCheck()
        speechAllowed = check.ok
        outputName = check.name              // ADDED 2026-11-25 (D4c)
        outputIcon = currentOutputIcon()     // ADDED 2026-11-25 (D4c)
        // ADDED 2026-12-07 (Sal): when the radio is turned off and on, iOS moves the output to it.
        // Only while idle (transmitting always routes to the radio) and not right after an over.
        if pttState == .idle && Date().timeIntervalSince(lastTxEnd) > 3 {
            if lastSpeechOK == true && !check.ok {
                radioTookOver = true
                // HYPOTHESIS: one session reset may let the headphones win back. Only when receive
                // isn't running (a reset would stop a working receiver).
                if !takeoverResetTried && (live == nil || !(live?.engine.isRunning ?? false)) {
                    takeoverResetTried = true
                    Task { await onAudioSessionQueue { prepareSessionForPickerBlocking() } }
                }
            }
            if check.ok {
                radioTookOver = false
                takeoverResetTried = false
            }
            lastSpeechOK = check.ok
        }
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
