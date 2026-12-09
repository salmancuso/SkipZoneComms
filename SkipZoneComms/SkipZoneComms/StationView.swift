//
//  StationView.swift
//  SkipZone Comms: Station tab. Callsign, grid square (typed or from GPS), radio frequency,
//  status message and the FreeDV Reporter on/off switch (feature C1).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//

import SwiftUI
import UIKit

// Settings keys (shared with reporterConfigFromSettings below).
private let kCallsign = "stationCallsign"
private let kGrid = "stationGrid"
private let kFrequencyMHz = "stationFrequencyMHz"
private let kMessage = "stationMessage"
private let kReportingOn = "reportingOn"
private let kGridDigits = "gridDigits"

private let defaultFrequencyMHz = "14.236"
private let defaultMessage = "SkipZone Comms (iPhone)"

/// Build the Reporter settings from saved values. nil if callsign or grid isn't valid yet.
func reporterConfigFromSettings() -> ReporterConfig? {
    let d = UserDefaults.standard
    let callsign = (d.string(forKey: kCallsign) ?? "").uppercased().trimmingCharacters(in: .whitespaces)
    let grid = normalizedGrid(d.string(forKey: kGrid) ?? "")
    guard !callsign.isEmpty, isValidGrid(grid) else { return nil }
    var c = ReporterConfig()
    c.callsign = callsign
    c.grid = grid
    let mhz = Double(d.string(forKey: kFrequencyMHz) ?? defaultFrequencyMHz) ?? 0
    c.frequencyHz = UInt64(max(0, mhz * 1_000_000).rounded())
    c.message = d.string(forKey: kMessage) ?? defaultMessage
    c.os = "iOS " + UIDevice.current.systemVersion
    return c
}

/// Called at launch (ContentView) so reporting resumes if it was left on.
func startReporterIfEnabled() {
    guard UserDefaults.standard.bool(forKey: kReportingOn), let cfg = reporterConfigFromSettings() else { return }
    reporterStart(cfg)
}

/// ADDED 2026-12-07 (Sal, dark mode #2): tinted card background that stays vivid in dark mode.
/// Light mode keeps the old look (about 12%); dark mode uses a stronger tint so the card still pops on black.
func cardTint(_ base: UIColor, light: CGFloat = 0.12, dark: CGFloat = 0.28) -> Color {
    Color(uiColor: UIColor { traits in
        base.withAlphaComponent(traits.userInterfaceStyle == .dark ? dark : light)
    })
}

struct StationView: View {
    @AppStorage(kCallsign) private var callsign = ""
    @AppStorage(kGrid) private var grid = ""
    @AppStorage(kFrequencyMHz) private var frequencyMHz = defaultFrequencyMHz
    @AppStorage(kMessage) private var message = defaultMessage
    @AppStorage(kReportingOn) private var reportingOn = false
    @AppStorage(kGridDigits) private var gridDigits = 6
    // ADDED 2026-11-25 (D2): display settings (keys live in DisplayFormat.swift)
    @AppStorage(kTimeShowUTC) private var timeShowUTC = false
    @AppStorage(kUnitsMetric) private var unitsMetric = false
    @AppStorage(kSetupComplete) private var setupComplete = false   // ADDED 2026-11-25 (setup)
    // @AppStorage(kTxLevelDb) private var txLevelDb: Double = 0       // ADDED 2026-11-27: TX audio level (dB)
    @AppStorage(kTxLevelDb) private var txLevelDb: Double = 5       // CHANGED 2026-12-07 (Sal): default +5 dB
    @AppStorage(kMicAgcOn) private var micAgcOn = true              // ADDED 2026-11-29: mic AGC + limiter
    @AppStorage(kMicPresenceOn) private var micPresenceOn = false   // ADDED 2026-11-29: voice presence EQ (default OFF after Sal's test)
    @AppStorage(kPttTapToggle) private var pttTapToggle = false     // ADDED 2026-12-03 (Sal): tap to talk (default: press and hold)
    // ADDED 2026-11-25 (D7b): callsign lookup settings (password lives in the Keychain, not here)
    @AppStorage(kCallsignLookupOn) private var lookupOn = true
    @AppStorage(kHamQTHUsername) private var hamqthUser = ""
    @State private var hamqthPass = ""
    @State private var hamqthNote = ""
    @State private var hamqthOK = false
    @State private var hamqthBusy = false

    @State private var gpsBusy = false
    @State private var gpsNote = ""
    @State private var shared = ReporterShared()
    @FocusState private var keyboardUp: Bool   // ADDED 2026-11-25: lets the Done button close the keyboard
    // ADDED 2026-12-03 (Sal): Headphones section shows the current speech output
    @State private var hpName = ""
    @State private var hpIcon = "speaker.wave.2.fill"
    @State private var hpOK = true

    var body: some View {
        NavigationStack {
            Form {
                // ADDED 2026-11-29 (Sal): Radio setup tips at the very top, made to stand out
                Section {
                    NavigationLink {
                        RadioTipsView()
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "book.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.orange))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Radio setup tips").font(.headline)
                                Text("Settings for the QMX and FT-891, TX level, bench testing. Start here.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                // .listRowBackground(Color.orange.opacity(0.12))
                .listRowBackground(cardTint(.systemOrange))   // CHANGED (Sal, dark mode #2): stronger tint in dark mode

                // ADDED 2026-12-03 (Sal): User guide, right below Radio setup tips
                Section {
                    NavigationLink {
                        UserGuideView()
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "questionmark.circle.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.blue))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("User guide").font(.headline)
                                Text("How every screen works, why RADE gets through, and troubleshooting.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                // .listRowBackground(Color.blue.opacity(0.10))
                .listRowBackground(cardTint(.systemBlue, light: 0.10))   // CHANGED (Sal, dark mode #2)

                Section("Station") {
                    // CHANGED 2026-12-03 (Sal, polish #4): labeled fields (were bare text fields)
                    LabeledContent("Callsign") {
                        TextField("e.g. W6SAL", text: $callsign)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .onSubmit { restartIfReporting() }
                    }

                    LabeledContent("Grid square") {
                        TextField("e.g. CM97bg", text: $grid)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .onSubmit { grid = normalizedGrid(grid); restartIfReporting() }
                    }
                    if !grid.isEmpty && !isValidGrid(grid) {
                        Text("A grid looks like CM97 or CM97bg.")
                            .font(.caption).foregroundStyle(.orange)
                    }

                    Picker("GPS grid size", selection: $gridDigits) {
                        Text("4 (CM97)").tag(4)
                        Text("6 (CM97bg)").tag(6)
                    }
                    .pickerStyle(.segmented)

                    Button {
                        useGPS()
                    } label: {
                        Label(gpsBusy ? "Finding your location..." : "Use GPS for my grid",
                              systemImage: "location.fill")
                    }
                    .disabled(gpsBusy)
                    if !gpsNote.isEmpty {
                        Text(gpsNote).font(.caption).foregroundStyle(.secondary)
                    }
                }

                Section("Radio frequency (dial, MHz)") {
                    TextField("14.236", text: $frequencyMHz)
                        .keyboardType(.decimalPad)
                        .focused($keyboardUp)   // ADDED 2026-11-25
                    // Text("The iPhone can't read the radio's dial yet, so type what the radio shows.")
                    Text("The iPhone can't read the radio's dial, so type what the radio shows.")   // CHANGED 2026-12-03 (Sal): dropped "yet"
                        .font(.caption).foregroundStyle(.secondary)
                }

                // ADDED 2026-12-03 (Sal): choose Bluetooth / wired headphones here too (same picker as COMMS).
                // Settings never changes the audio session itself, so a running receiver isn't disturbed.
                Section {
                    HStack(spacing: 10) {
                        Image(systemName: hpIcon)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hpName.isEmpty ? "--" : hpName)
                            Text(hpOK ? "Decoded voice plays here" : "Muted: output is the radio. Choose headphones.")
                                .font(.caption)
                                .foregroundStyle(hpOK ? Color.secondary : Color.orange)
                        }
                    }
                    Button {
                        openRoutePicker()
                    } label: {
                        Label("Choose headphones", systemImage: "airplayaudio")
                    }
                } header: {
                    Text("Headphones")
                } footer: {
                    // Text("Bluetooth headphones must be paired in the iPhone's Settings app first. You can also tap the Listening On tile on COMMS.")
                    // CHANGED 2026-12-07 (Sal): say plainly that the headphone mic isn't used
                    Text("Headphones are for listening only. When you transmit, talk into the iPhone's own microphone (at the bottom edge); the headphone mic isn't used. Bluetooth headphones must be paired in the iPhone's Settings app first. You can also tap the Listening On tile on COMMS.")
                }
                .task {
                    while !Task.isCancelled {   // keep the name current if the route changes
                        let check = speechOutputCheck()
                        hpName = check.name
                        hpOK = check.ok
                        hpIcon = currentOutputIcon()
                        try? await Task.sleep(for: .seconds(1))
                    }
                }

                // ADDED 2026-11-25 (D5): transmit settings placeholder (Phase 2 fills this in)
                Section("Transmit") {
                    LabeledContent("PTT method", value: "Radio VOX")
                    // ADDED 2026-12-03 (Sal): tap to talk for long overs
                    Toggle("Tap to talk", isOn: $pttTapToggle)
                    Text("Off: press and hold to talk. On: tap once to transmit, tap again to stop. Good for long overs. The 2-minute limit still applies.")
                        .font(.caption).foregroundStyle(.secondary)
                    // ADDED 2026-11-27 (Sal): TX audio level, like SkipJS8's TX level setting
                    HStack {
                        Text("TX audio level")
                        Spacer()
                        Text(txLevelDb > 6 ? String(format: "%+.0f dB (full + limiting)", txLevelDb)
                                           : String(format: "%+.0f dB (peak %.0f dBFS)", txLevelDb, -6 + txLevelDb))
                            .monospacedDigit().foregroundStyle(.secondary)
                            .lineLimit(1)                  // ADDED 2026-12-03 (Sal, polish #4): one line
                            .minimumScaleFactor(0.75)
                    }
                    Slider(value: $txLevelDb, in: Double(txMinLevelDb)...Double(txTestMaxLevelDb), step: 1)
                    // Text("QMX: start at +6 dB (it expects full-scale USB audio). FT-891 + Digirig: start at 0 dB and keep the ALC barely moving. Set it on a dummy load first.")
                    // CHANGED 2026-12-03 (Sal): 0 dB worked on both the QMX and the FT-891
                    // Text("Start at 0 dB on a dummy load and keep the ALC barely moving. That worked on both the QMX and the FT-891.")
                    // CHANGED 2026-12-07 (Sal): default is +5 dB now
                    Text("Starts at +5 dB. Test on a dummy load: if the ALC is pegged, dial it back; if the radio won't key, nudge it up.")
                        .font(.caption).foregroundStyle(.secondary)
                    // ADDED 2026-11-29: mic AGC + limiter toggle (default on)
                    Toggle("Mic AGC + limiter", isOn: $micAgcOn)
                    Text("Keeps your voice at a steady level and stops clipping before it's encoded. Leave it on unless you're testing.")
                        .font(.caption).foregroundStyle(.secondary)
                    // ADDED 2026-11-29: presence EQ toggle (default OFF; comment fixed 2026-12-03)
                    Toggle("Voice presence EQ", isOn: $micPresenceOn)
                    Text("Experimental. RADE's voice model rebuilds speech, so EQ can change how you sound. Off is usually most natural.")
                        .font(.caption).foregroundStyle(.secondary)
                    // CHANGED 2026-11-29: transmit works now (was "Transmit is coming in a future update...")
                    // Text("Hold HOLD TO TALK on COMMS to transmit. The radio's VOX keys it. QMX: set Menu > SSB > Input to USB (not Auto).")
                    // CHANGED 2026-12-03 (Sal): wording follows hold / tap mode
                    Text(pttTapToggle
                         ? "Tap TAP TO TALK on COMMS to transmit, and tap again to stop. The radio's VOX keys it. QMX: set Menu > SSB > Input to USB (not Auto)."
                         : "Hold HOLD TO TALK on COMMS to transmit. The radio's VOX keys it. QMX: set Menu > SSB > Input to USB (not Auto).")
                        .font(.caption).foregroundStyle(.secondary)
                }

                // ADDED 2026-11-25 (D2): Local/UTC and Imperial/Metric
                Section("Display") {
                    Picker("Time shown as", selection: $timeShowUTC) {
                        Text("Local").tag(false)
                        Text("UTC").tag(true)
                    }
                    .pickerStyle(.segmented)
                    Picker("Units", selection: $unitsMetric) {
                        Text("Imperial (mi)").tag(false)
                        Text("Metric (km)").tag(true)
                    }
                    .pickerStyle(.segmented)
                    Text("Example: \(formatClock(Date(), utc: timeShowUTC)) · \(formatDistance(meters: 1_609_344, metric: unitsMetric)). Applies to the map and Last heard. Log exports always use UTC.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Section("FreeDV Reporter") {
                    // TextField("Status message", text: $message)
                    // CHANGED 2026-12-03 (Sal): labeled so it's clear this is editable and where it shows
                    LabeledContent("Message") {
                        TextField("Your message", text: $message)
                            .multilineTextAlignment(.trailing)
                    }
                    Text("Shows in the Message column on qso.freedv.org, e.g. your name and town.")
                        .font(.caption).foregroundStyle(.secondary)
                    Toggle("Report to qso.freedv.org", isOn: $reportingOn)
                        .disabled(!canReport && !reportingOn)
                    HStack {
                        Text("Status")
                        Spacer()
                        Text(shared.state.rawValue).foregroundStyle(statusColor)
                    }
                    if !shared.detail.isEmpty {
                        Text(shared.detail).font(.caption).foregroundStyle(.secondary)
                    }
                    if !canReport {
                        Text("Enter a callsign and a valid grid square to turn reporting on.")
                            .font(.caption).foregroundStyle(.orange)
                    }
                    // Text("When on, your callsign, grid square, frequency and what you receive are shown publicly on qso.freedv.org, the same as FreeDV.")
                    // CHANGED 2026-12-03 (Sal): same wording as Setup
                    Text("When on, your callsign, grid square, frequency and the stations you hear are shown publicly on qso.freedv.org, the same as FreeDV.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                // ADDED 2026-11-25 (D7b): online callsign lookup (callook.info + HamQTH)
                Section {
                    Toggle("Look up names online", isOn: $lookupOn)
                    // CHANGED (Sal, dark mode #3): labeled fields, like Station
                    LabeledContent("HamQTH username") {
                        TextField("optional", text: $hamqthUser)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    LabeledContent("HamQTH password") {
                        SecureField(keychainReadPassword(account: hamqthKeychainAccount) == nil
                                    ? "optional" : "saved",
                                    text: $hamqthPass)
                            .multilineTextAlignment(.trailing)
                    }
                    Button(hamqthBusy ? "Checking..." : "Save and test HamQTH login") {
                        saveHamQTHLogin()
                    }
                    .disabled(hamqthBusy || hamqthUser.trimmingCharacters(in: .whitespaces).isEmpty)
                    if !hamqthNote.isEmpty {
                        Text(hamqthNote).font(.caption).foregroundStyle(hamqthOK ? .green : .orange)
                    }
                } header: {
                    Text("Callsign lookup")
                } footer: {
                    Text("US callsigns use callook.info (no account needed). Everyone else uses HamQTH: make a free account at hamqth.com. Your password is stored in the iPhone Keychain. Only names and city/state are shown, never street addresses.")
                }

                // ADDED 2026-11-25 (D3): the old Tests tab lives here now
                // Section("More") {
                Section {   // CHANGED 2026-12-03: header/footer form so the thank-you line can sit below
                    // MOVED 2026-11-29 (Sal): Radio setup tips now sit at the top of Settings.
                    // NavigationLink { RadioTipsView() } label: { Label("Radio tips", systemImage: "lightbulb") }
                    NavigationLink {
                        DecodeTestView()
                            .onAppear { stopActiveLiveRx() }   // ADDED 2026-11-25 (D4a): tests need the audio session
                    } label: {
                        Label("Diagnostics (decode tests)", systemImage: "checklist")
                    }
                    Text("Opening Diagnostics stops receive on COMMS.")   // ADDED 2026-11-25 (D4a)
                        .font(.caption).foregroundStyle(.secondary)
                    // ADDED 2026-12-03 (Sal): thanks to the FreeDV team + open-source notices
                    NavigationLink {
                        AcknowledgementsView()
                    } label: {
                        Label("Acknowledgements", systemImage: "heart")
                    }
                    // ADDED 2026-11-25 (D7a): credit for the bundled country data
                    // Text("Country data: cty.dat, Amateur Radio Country Files by Jim Reisert, AD1C (country-files.com), used with permission.")
                    // CHANGED 2026-12-03 (Sal): no "used with permission", consistent with the other credits
                    Text("Country data: cty.dat, Amateur Radio Country Files by Jim Reisert, AD1C (country-files.com).")
                        .font(.caption).foregroundStyle(.secondary)
                    // ADDED 2026-11-25 (setup): bring back the first-run setup
                    Button {
                        setupComplete = false
                    } label: {
                        Label("Run setup again", systemImage: "arrow.counterclockwise")
                    }
                } header: {
                    Text("More")
                } footer: {
                    // ADDED 2026-12-03 (Sal): one-line thank-you at the very bottom of Settings
                    Text("FreeDV RADE by David Rowe VK5DGR and the FreeDV team. Thank you.")
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 8)
                }
            }
            .navigationTitle("Settings")   // CHANGED 2026-11-29 (Sal): was "Station"
            // ADDED 2026-11-25: the number pad has no return key, so add a Done button above
            // the keyboard, and let a drag on the form dismiss it too.
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        keyboardUp = false
                        // Also closes the keyboard for the other text fields on this form.
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                                        to: nil, from: nil, for: nil)
                    }
                    .bold()
                }
            }
        }
        .onChange(of: reportingOn) {
            if reportingOn { startReporting() } else { reporterStop() }
        }
        .onChange(of: frequencyMHz) {
            if let hz = frequencyHz { reporterSetFrequency(hz: hz) }
        }
        .onChange(of: message) { reporterSetMessage(message) }
        .task {
            while !Task.isCancelled {
                shared = readReporterShared()
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    private var canReport: Bool {
        !callsign.trimmingCharacters(in: .whitespaces).isEmpty && isValidGrid(grid)
    }

    private var frequencyHz: UInt64? {
        guard let mhz = Double(frequencyMHz), mhz > 0 else { return nil }
        return UInt64((mhz * 1_000_000).rounded())
    }

    private var statusColor: Color {
        switch shared.state {
        case .connected: return .green
        case .connecting: return .orange
        case .error: return .red
        case .off: return .secondary
        }
    }

    private func startReporting() {
        guard let cfg = reporterConfigFromSettings() else {
            reportingOn = false
            return
        }
        reporterStart(cfg)
    }

    private func restartIfReporting() {
        if reportingOn { startReporting() }
    }

    // ADDED 2026-11-25 (D7b): save the HamQTH password to the Keychain and try a login.
    private func saveHamQTHLogin() {
        hamqthUser = hamqthUser.trimmingCharacters(in: .whitespaces)
        if !hamqthPass.isEmpty {
            keychainSavePassword(hamqthPass, account: hamqthKeychainAccount)
            hamqthPass = ""
        }
        hamqthBusy = true
        hamqthNote = ""
        Task {
            let result = await hamqthSession(forceNew: true)
            hamqthOK = result.id != nil
            hamqthNote = hamqthOK ? "HamQTH login works." : (result.error ?? "HamQTH login failed.")
            hamqthBusy = false
        }
    }

    private func useGPS() {
        gpsBusy = true
        gpsNote = ""
        Task {
            do {
                let g = try await currentGridFromGPS(characters: gridDigits)
                grid = g
                gpsNote = "Grid set from GPS: \(g)"
                restartIfReporting()
            } catch GridLookupError.denied {
                gpsNote = "Location access is off. Allow it in Settings > Privacy & Security > Location Services > SkipZone Comms, or type your grid."
            } catch {
                gpsNote = "Couldn't get a location fix. Try again near a window, or type your grid."
            }
            gpsBusy = false
        }
    }
}

#Preview {
    StationView()
}
