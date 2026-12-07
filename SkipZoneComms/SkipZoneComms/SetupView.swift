//
//  SetupView.swift
//  SkipZone Comms: first-run setup (Sal's request, 2026-11-25).
//  Shown full screen until finished; Station > More > "Run setup again" brings it back.
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Steps:
//   0 Welcome
//   1 Who's operating (licensed, or with a licensed control operator, e.g. at a club station)
//   2 Callsign + grid (GPS permission or typed)
//   3 Radio + headphones
//   4 Quiet the iPhone (all three boxes required)
//   5 How you talk on the air (both boxes required)   ADDED 2026-12-07 (Sal)
//   6 FreeDV Reporter (public sharing, optional)      (was 5)
//   7 Ready: first listen                              (was 6)
//
//  Note on step 4: iOS doesn't let apps read the silent switch, Focus or keyboard-sound
//  settings, so this is the user's confirmation, not a check. Whether system sounds would
//  actually reach the radio during TX is UNVERIFIED (test in Phase 2); we guard against it anyway.
//  Structs and free functions only. Saves into the same settings the Station tab uses.
//

import SwiftUI
import UIKit
import AVKit
import AVFAudio

// MARK: - Setting keys

let kSetupComplete = "setupComplete"
let kLicenseMode = "licenseMode"            // "licensed" or "controlOperator"
let kQuietAcknowledged = "quietAcknowledged"

/// Loose callsign check: W6SAL, K6S, VK3TPM, 2E0ABC, W6SAL/P, VE3/W6SAL.
func looksLikeCallsign(_ s: String) -> Bool {
    let c = s.uppercased().trimmingCharacters(in: .whitespaces)
    let pattern = #"^([A-Z0-9]{1,4}/)?[A-Z0-9]{1,3}[0-9][A-Z0-9]{0,3}[A-Z](/[A-Z0-9]{1,4})?$"#
    return c.range(of: pattern, options: .regularExpression) != nil
}

// MARK: - The setup screen

struct SetupView: View {
    @AppStorage(kSetupComplete) private var setupComplete = false
    @AppStorage(kLicenseMode) private var licenseMode = ""
    @AppStorage(kQuietAcknowledged) private var quietAcknowledged = false
    // Same keys as StationView, so setup and Station always agree.
    @AppStorage("stationCallsign") private var callsign = ""
    @AppStorage("stationGrid") private var grid = ""
    @AppStorage("gridDigits") private var gridDigits = 6
    @AppStorage("reportingOn") private var reportingOn = false

    @State private var step = 0
    @State private var gpsBusy = false
    @State private var gpsNote = ""
    @State private var quietSilent = false
    @State private var quietFocus = false
    @State private var quietSounds = false
    // ADDED 2026-12-07 (Sal): "How you talk on the air" step
    @State private var talkHeadphones = false
    @State private var talkClose = false
    @State private var routeText = ""
    @State private var outputOK = false
    @State private var outputName = ""
    @State private var outputIcon = "speaker.wave.2.fill"

    // private let lastStep = 6
    private let lastStep = 7   // CHANGED 2026-12-07 (Sal): new "How you talk on the air" step

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    stepContent
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollDismissesKeyboard(.interactively)
            footer
        }
        .onAppear {
            if activeLiveRx == nil { prepareSessionForPicker() }   // so AirPods show in the picker
        }
        .task {
            while !Task.isCancelled {           // keep the radio/headphones lines current
                refreshRoute()
                try? await Task.sleep(for: .milliseconds(500))
            }
        }
    }

    // MARK: Header and footer

    private var header: some View {
        HStack {
            Button("Back") { withAnimation { step -= 1 } }
                .opacity(step > 0 ? 1 : 0)
                .disabled(step == 0)
            Spacer()
            HStack(spacing: 6) {
                ForEach(0...lastStep, id: \.self) { i in
                    Capsule()
                        .fill(i <= step ? Color.orange : Color.secondary.opacity(0.3))
                        .frame(width: i == step ? 22 : 8, height: 8)
                }
            }
            Spacer()
            // Someone re-running setup can close it without changes.
            Button("Close") { setupComplete = true }
                .opacity(quietAcknowledged ? 1 : 0)
                .disabled(!quietAcknowledged)
        }
        .padding(.horizontal)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }

    private var footer: some View {
        VStack(spacing: 6) {
            if let hint = blockedHint {
                Text(hint).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            Button {
                next()
            } label: {
                // Text(step == lastStep ? "Start listening" : "Next")
                Text(step == lastStep ? "Finish setup" : "Next")   // CHANGED 2026-12-03 (Sal): it closes setup; it doesn't start receive
                    .bold()
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            .controlSize(.large)
            .disabled(!canContinue)
        }
        .padding()
    }

    // MARK: Steps

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case 0: welcomeStep
        case 1: licenseStep
        case 2: stationStep
        case 3: radioStep
        case 4: quietStep
        // case 5: reporterStep
        case 5: talkStep        // ADDED 2026-12-07 (Sal)
        case 6: reporterStep    // CHANGED 2026-12-07: was case 5
        default: readyStep
        }
    }

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "dot.radiowaves.left.and.right")
                .font(.system(size: 56))
                .foregroundStyle(.orange)
                .padding(.top, 24)
            Text("SkipZone Comms").font(.largeTitle).bold()
            Text("Talk through the skip zone.").font(.title3).foregroundStyle(.orange)
            // Text("FreeDV RADE digital voice on your iPhone. Plug in your HF radio, listen to RADE stations around the world, and soon talk back.")
            // CHANGED 2026-12-03 (Sal): transmit works now
            Text("FreeDV RADE digital voice on your iPhone. Plug in your HF radio, listen to RADE stations around the world, and talk back.")
            Text("Setup takes about 3 minutes.").foregroundStyle(.secondary)
            Text("FreeDV RADE compatible. Free, no ads.").font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var licenseStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepTitle("Who's operating?", "Step 1 of 7")
            choiceCard(id: "licensed", icon: "person.text.rectangle",
                       title: "I'm a licensed ham",
                       detail: "I'll use my own callsign.")
            choiceCard(id: "controlOperator", icon: "person.2",
                       title: "I'm with a licensed control operator",
                       detail: "For example, a new operator at a club station using the club's callsign.")
            Text("Transmitting on the ham bands needs a license, or a licensed control operator right there with you. Anyone can listen.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var stationStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepTitle("Your station", "Step 2 of 7")

            Text(licenseMode == "controlOperator" ? "Station callsign (club or control operator)" : "Your callsign")
                .font(.headline)
            TextField("W6SAL", text: $callsign)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .font(.title2.monospaced())
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.12)))
            if !callsign.isEmpty && !looksLikeCallsign(callsign) {
                Text("That doesn't look like a callsign yet (like W6SAL or K6S).")
                    .font(.caption).foregroundStyle(.orange)
            }

            Text("Grid square").font(.headline).padding(.top, 6)
            HStack {
                TextField("CM97bg", text: $grid)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.done)
                    .onSubmit { grid = normalizedGrid(grid) }
                    .font(.title2.monospaced())
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.12)))
                Button {
                    useGPS()
                } label: {
                    Label(gpsBusy ? "Finding..." : "Use my location", systemImage: "location.fill")
                }
                .buttonStyle(.bordered)
                .disabled(gpsBusy)
            }
            Picker("Grid size", selection: $gridDigits) {
                Text("4 (CM97)").tag(4)
                Text("6 (CM97bg)").tag(6)
            }
            .pickerStyle(.segmented)
            if !gpsNote.isEmpty {
                Text(gpsNote).font(.caption).foregroundStyle(.secondary)
            }
            if !grid.isEmpty && !isValidGrid(normalizedGrid(grid)) {
                Text("A grid looks like CM97 or CM97bg.").font(.caption).foregroundStyle(.orange)
            }
            Text("Your location is only used to work out your grid square. It stays on this iPhone unless you turn on FreeDV Reporter later.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var radioStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepTitle("Radio and headphones", "Step 3 of 7")
            numbered(1, "Plug the radio (or its interface, like a Digirig) into the iPhone's USB-C port.")
            numbered(2, "Set the radio to USB or LSB, not Digi or Data.")
            numbered(3, "Turn the radio's noise reduction off.")
            // numbered(4, "Tap the tile below and pick your headphones. Speech never plays into the radio.")
            // CHANGED 2026-12-07 (Sal): headphones are for listening only
            numbered(4, "Tap the tile below and pick your headphones. They're for listening only: when you transmit, talk into the iPhone's own microphone (bottom edge). Speech never plays into the radio.")
            HeadphonesTile(name: outputName, ok: outputOK, icon: outputIcon)
                .frame(height: 110)
            Text(routeText).font(.footnote).foregroundStyle(.secondary)
            // ADDED 2026-11-29: the two settings that cost us the most time on the bench
            VStack(alignment: .leading, spacing: 6) {
                Label("Using a QRP Labs QMX? Set Menu > SSB > Input to USB (not Auto), or it won't transmit.", systemImage: "lightbulb")
                Label("Using a Digirig with an FT-891? USB mode (not DATA), and menu 11-05 SSB MIC SELECT = REAR.", systemImage: "lightbulb")
                Text("More in Settings > Radio setup tips.")
                    .foregroundStyle(.secondary)
            }
            .font(.footnote)
            .padding(12)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            Text("No radio handy? You can finish setup now and plug it in later.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var quietStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepTitle("Quiet the iPhone", "Step 4 of 7")
            Text("When you transmit, the iPhone's sound goes to the radio. A text alert, keyboard click or lock sound could go out over the air. Turn these off before every session.")
            checkRow(isOn: $quietSilent, title: "Silent mode is on",
                     detail: "Ring/Silent switch, Action button, or Control Center. SkipZone Comms still plays in Silent mode.")
            checkRow(isOn: $quietFocus, title: "Do Not Disturb (or a Focus) is on",
                     detail: "Control Center > Focus. Stops notification sounds and calls from interrupting.")
            checkRow(isOn: $quietSounds, title: "Keyboard clicks and Lock Sound are off",
                     detail: "Settings > Sounds & Haptics > Keyboard Feedback, and Lock Sound.")
            Text("The app can't check these for you, so it asks you to confirm.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    // ADDED 2026-12-07 (Sal): front and center, so nobody leaves the iPhone on the table
    // thinking their headphones carry their voice.
    private var talkStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepTitle("How you talk on the air", "Step 5 of 7")
            HStack(spacing: 28) {
                VStack(spacing: 6) {
                    Image(systemName: "headphones").font(.system(size: 40))
                    Text("Hear").font(.caption.bold())
                }
                .foregroundStyle(.blue)
                VStack(spacing: 6) {
                    ZStack(alignment: .bottom) {
                        Image(systemName: "iphone").font(.system(size: 52))
                        Image(systemName: "mic.fill").font(.caption.bold()).padding(.bottom, 8)
                    }
                    Text("Talk").font(.caption.bold())
                }
                .foregroundStyle(.orange)
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            Text("Your headphones only play what you hear. Your voice always goes in through the iPhone's own microphone, at the bottom edge.")
            checkRow(isOn: $talkHeadphones, title: "My headphones are for listening only",
                     detail: "The app never uses the headphone mic, even on AirPods or other Bluetooth headsets.")
            checkRow(isOn: $talkClose, title: "I'll hold the iPhone close to my mouth",
                     detail: "Talk into the bottom edge, like a phone call. Don't leave the iPhone on the table; the other station may not hear you clearly.")
        }
    }

    private var reporterStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepTitle("Show up on the map?", "Step 6 of 7")
            Toggle("Share on qso.freedv.org", isOn: $reportingOn)
                .font(.headline)
                .tint(.orange)
            Text("When on, your callsign, grid square, frequency and the stations you hear are shown publicly on qso.freedv.org, the same as the FreeDV app. It also fills the MAP tab with other stations.")
            Text("Don't report from the FreeDV app and SkipZone Comms with the same callsign at the same time; the site shows one row per callsign.")
                .font(.footnote).foregroundStyle(.secondary)
            Text("You can change this anytime in Settings.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var readyStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepTitle("You're set", "Step 7 of 7")
            VStack(alignment: .leading, spacing: 6) {
                summaryRow("Callsign", callsign.uppercased())
                summaryRow("Grid", normalizedGrid(grid))
                summaryRow("FreeDV Reporter", reportingOn ? "On" : "Off")
            }
            .padding()
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            Text("First listen").font(.headline)
            Text("Tune the radio to 14.236 USB (20 m, daytime) or 7.177 LSB (40 m, evening). Then open COMMS and tap Start receiving. RADE sounds like a soft hiss; the waterfall shows a wide block around 1.5 kHz.")
            Text("Tap the frequency tile on COMMS any time for the full list of calling frequencies.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    // MARK: Pieces

    private func stepTitle(_ title: String, _ count: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(count.uppercased())
                .font(.caption.weight(.semibold)).tracking(1.5).foregroundStyle(.orange)
            Text(title).font(.largeTitle).bold()
        }
        .padding(.top, 8)
    }

    private func choiceCard(id: String, icon: String, title: String, detail: String) -> some View {
        Button {
            licenseMode = id
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: icon).font(.title2).frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: licenseMode == id ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(licenseMode == id ? Color.orange : Color.secondary)
            }
            .padding()
            .background(RoundedRectangle(cornerRadius: 12)
                .stroke(licenseMode == id ? Color.orange : Color.secondary.opacity(0.3), lineWidth: 2))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func checkRow(isOn: Binding<Bool>, title: String, detail: String) -> some View {
        Button {
            isOn.wrappedValue.toggle()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: isOn.wrappedValue ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundStyle(isOn.wrappedValue ? Color.orange : Color.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(detail).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding()
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func numbered(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(n)")
                .font(.footnote.bold())
                .frame(width: 24, height: 24)
                .background(Circle().stroke(Color.orange, lineWidth: 2))
            Text(text)
        }
    }

    private func summaryRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value.isEmpty ? "--" : value).font(.body.monospaced()).bold()
        }
    }

    // MARK: Logic

    private var canContinue: Bool {
        switch step {
        case 1: return !licenseMode.isEmpty
        case 2: return looksLikeCallsign(callsign) && isValidGrid(normalizedGrid(grid))
        case 4: return quietSilent && quietFocus && quietSounds
        case 5: return talkHeadphones && talkClose   // ADDED 2026-12-07 (Sal)
        default: return true
        }
    }

    private var blockedHint: String? {
        guard !canContinue else { return nil }
        switch step {
        case 1: return "Pick one to continue."
        case 2: return "Enter a callsign and a grid square to continue."
        case 4: return "Check all three to continue."
        case 5: return "Check both to continue."   // ADDED 2026-12-07 (Sal)
        default: return nil
        }
    }

    private func next() {
        if step == 2 {
            callsign = callsign.uppercased().trimmingCharacters(in: .whitespaces)
            grid = normalizedGrid(grid)
        }
        if step < lastStep {
            withAnimation { step += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        quietAcknowledged = true
        // Restart reporting so a changed callsign/grid takes effect (or stop it if turned off).
        reporterStop()
        if reportingOn { startReporterIfEnabled() }
        setupComplete = true
    }

    private func refreshRoute() {
        routeText = currentRouteText()
        let check = speechOutputCheck()
        outputOK = check.ok
        outputName = check.name
        outputIcon = currentOutputIcon()
    }

    // Same messages as the Station tab's GPS button.
    private func useGPS() {
        gpsBusy = true
        gpsNote = ""
        Task {
            do {
                let g = try await currentGridFromGPS(characters: gridDigits)
                grid = g
                gpsNote = "Grid set from GPS: \(g)"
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
    SetupView()
}
