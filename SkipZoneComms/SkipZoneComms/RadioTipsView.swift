//
//  RadioTipsView.swift
//  SkipZone Comms: "Radio tips" page (Station > More). Lessons from the bench, 2026-11-27/29.
//  Created 2026-11-29 by Claude for Sal Mancuso (W6SAL).
//
//  Plain text in a List; no logic. Sources: QRP Labs QMX SSB page + manual, FreeDV docs,
//  and our own bench tests (see handoff.md / docs/Phase2-TX-Plan.md).
//

import SwiftUI

struct RadioTipsView: View {
    var body: some View {
        List {
            Section("Any radio with a sound card") {
                // CHANGED 2026-11-29 (Sal): frequencies only, not a mix of bands and frequencies
                tip("Use SSB, not a data or digi mode", "RADE needs USB or LSB: LSB below 10 MHz, USB above 10 MHz. Exception: the channels near 5.3 MHz use USB. Single-tone digi modes won't carry it.")
                tip("Set the radio's transmit audio source", "Most radios have a setting for where transmit audio comes from (mic, USB, rear/data jack). Check it first; it's the most common reason a radio won't transmit.")
                tip("Keying", "SkipZone Comms sends audio; the radio's VOX (or auto-keying on audio) switches it to transmit.")
                tip("Keep it clean", "Turn off the radio's speech processor and noise reduction for RADE.")
            }

            // CHANGED 2026-11-29 (Sal): one section per radio; every setting is tagged
            // TX (red, arrow up), RX (green, arrow down) or TX + RX (blue, both arrows).
            // Frequencies only (no band names mixed in). Earlier versions: backup/RadioTipsView-20261129*.swift.

            Section {
                HStack(spacing: 16) {
                    tagLabel(.tx)
                    tagLabel(.rx)
                    tagLabel(.both)
                }
                .font(.footnote)
            } header: {
                Text("Key")
            }

            Section {
                setting("Connection", "USB-C cable straight to the iPhone",
                        "The QMX is its own sound card (48 kHz, stereo). No interface needed.", .both)
                setting("Mode", "USB above 10 MHz, LSB below 10 MHz",
                        "Never Digi: Digi mode is single-tone only (FT8, JS8) and won't carry RADE. The channels near 5.3 MHz use USB.", .both)
                setting("Menu > SSB > Input", "USB   (default: Auto)",
                        "REQUIRED. With Auto, the QMX never transmitted USB audio in SSB mode, from the iPhone or from FreeDV on a computer. This one setting cost us an evening.", .tx)
                // CHANGED 2026-11-30 (Sal): record bench values; split threshold and hold into their own rows
                setting("VOX", "On",
                        "QMX VOX keys on USB audio once SSB Input is USB.", .tx)
                setting("VOX Threshold", "0",
                        "Percent of full-scale USB audio; 0 keys on any audio from the app. Quiet the iPhone (Silent mode or a Focus) so alert sounds don't key the radio.", .tx)
                setting("VOX Hold Time", "10   (1.0 s)",
                        "In tenths of a second. Keeps the radio keyed long enough to send the end-of-over callsign. If transmit drops out mid-over, raise it.", .tx)
                // CHANGED 2026-11-30 (Sal): record bench value and the reason
                setting("CAT timeout", "Disabled   (ours was 120 s)",
                        "QRP Labs says to disable it with VOX. Otherwise the radio can drop to receive at the same moment the app's 2-minute limit ends an over, cutting off your callsign at the end.", .tx)
                setting("SSB TX AGC / EQ", "Default (On)",
                        "The QMX processes SSB transmit audio by default. We left it on; FreeDV's QMX guide says turning it off may help.", .tx)
                setting("Power", "Fixed (about 5 W)",
                        "Low power: expect fewer contacts when conditions are quiet.", .tx)
                // setting("SkipZone Comms TX audio level", "0 dB",
                //         "Worked once SSB Input was USB. No boost needed.", .tx)
                // CHANGED 2026-12-07 (Sal): +5 dB default
                setting("SkipZone Comms TX audio level", "+5 dB (the default)",
                        "Worked once SSB Input was USB. Adjust to taste: lower it if the radio sounds overdriven.", .tx)
                setting("AGC", "On",
                        "Must stay on. With AGC off, no audio reaches the iPhone or computer.", .rx)
                setting("RX filter", "Widest (about 3 kHz)",
                        "RADE is about 1.5 kHz wide and needs room around it.", .rx)
                setting("AGC values (our defaults)", "Threshold S 8 · Slope 80 · Noise filter 10 · Hang 80 · Smooth 50 · Recovery 10 · Sample blocks 2 · Display On, 3 dB per bar",
                        "Write yours down before changing anything. Threshold S 0 made no difference for us.", .rx)
                setting("If audio goes silent", "Power-cycle, then replug USB",
                        "After menu changes the QMX's USB audio can stick. Turn it off and on, then unplug and replug the cable.", .both)
            } header: {
                Text("QRP Labs QMX")
            }

            Section {
                // CHANGED 2026-12-03 (Sal): ours is a Digirig DR-891, not a Digirig Mobile
                setting("Connection", "Digirig DR-891: plugs into the FT-891's rear DATA jack, USB-C to the iPhone",
                        "The Digirig is the sound card between the iPhone and the radio.", .both)
                setting("Mode", "USB   (not DATA)",
                        "Plain USB keeps the dial frequency honest. FT8 setups use DATA mode with OTHER DISP/SHIFT 1500; those settings don't apply to RADE. Use LSB below 10 MHz.", .both)
                setting("Menu 11-05 SSB MIC SELECT", "REAR   (default: MIC)",
                        "Takes SSB transmit audio from the Digirig. Set it back to MIC to use the hand mic.", .tx)
                setting("Menu 16-01 HF SSB PWR", "5 W on the bench",
                        "Start low on a dummy load. Raise it for on-air use, and set it back to your normal power afterwards.", .tx)
                // CHANGED 2026-12-03 (Sal): keying source found (DR-891 right-channel VOX fallback)
                setting("Keying", "The DR-891 keys it",
                        "The DR-891 transmits whenever it hears audio on the right channel (its built-in VOX fallback), so no CAT or radio VOX is needed. Leave the FT-891's own VOX off.", .tx)
                setting("Speech processor / noise reduction", "Off",
                        "Keep RADE's audio clean.", .both)
                // setting("SkipZone Comms TX audio level", "0 dB",
                //         "Keep the ALC barely moving.", .tx)
                // CHANGED 2026-12-07 (Sal): +5 dB default
                setting("SkipZone Comms TX audio level", "+5 dB (the default)",
                        "Keep the ALC barely moving; dial it back if it's pegged.", .tx)
                setting("ATT", "On for two-radio bench tests",
                        "With a transmitter inches away, the FT-891's receiver overloads. Overload looked like a smeared waterfall, a missing callsign, and a clipped last word.", .rx)
                setting("Computer input gain (FreeDV on a Mac)", "Low (start around -6 dB)",
                        "macOS: Audio MIDI Setup > USB Audio Device > Input. Ours was +8 dB and clipped badly. FreeDV's Level meter should sit around the middle.", .rx)
                setting("FreeDV Rig Control (Hamlib)", "Yaesu FT-891, 38400 baud, PTT via CAT",
                        "Also check \"Use USB/LSB instead of DIGU/DIGL\".", .both)
                setting("FreeDV frequency/mode control", "\"No frequency or mode changes\"",
                        "Otherwise Start Modem flips the FT-891 to DATA mode and the frequency moves, which makes RADE sound garbled.", .both)
                setting("FreeDV Speaker Level", "0 dB",
                        "Ours was at +20 dB, which made clean RADE sound clipped.", .rx)
                setting("FreeDV Reporting", "Off while SkipZone Comms reports",
                        "qso.freedv.org shows one row per callsign.", .both)
            } header: {
                Text("Yaesu FT-891 with a Digirig")
            }

            Section("TX audio level (Settings > Transmit)") {
                // tip("Start at 0 dB", "That worked on both the QMX and the FT-891. Raise it only if your radio won't key or puts out too little power.")
                // CHANGED 2026-12-07 (Sal): +5 dB default
                tip("Start at +5 dB (the default)", "That keyed reliably on both the QMX and the FT-891. If the ALC is pegged or the signal sounds overdriven, dial it back. Every radio is a little different, so find what works for yours.")
                tip("Watch ALC", "On radios with an ALC meter, keep it barely moving.")
                tip("Mic", "Leave Mic AGC + limiter on. Speak normally; the readout under the PTT button should sit in the green.")
            }

            Section("Testing with two radios on the bench") {
                tip("Use a dummy load", "Never test transmit into an antenna you aren't licensed to use.")
                tip("Avoid overload", "A transmitter inches away can overload the receiver. Turn on the receiving radio's ATT and turn down the computer's input gain (macOS: Audio MIDI Setup > the interface > Input). Overload shows up as a smeared waterfall, a missing callsign, and a clipped last word.")
                tip("Leave the decoder volume at 0 dB", "In FreeDV on a computer, a high Speaker Level makes clean RADE sound clipped.")
                tip("One report per callsign", "Don't report to qso.freedv.org from FreeDV and SkipZone Comms with the same callsign at the same time.")
            }

            Section("Before you transmit") {
                tip("Quiet the iPhone", "Silent mode on, Do Not Disturb on, keyboard clicks off. Anything the iPhone plays could go out over the air.")
                // tip("Listen first", "Make sure the frequency is clear before you call.")
                tip("Check the frequency first", "Make sure it's clear before you call.")   // CHANGED 2026-12-07 (Sal's writing rule)
                // ADDED 2026-12-07 (Sal): which microphone is used
                tip("Talk into the iPhone, not your headphones", "Headphones are for listening only. The app always transmits from the iPhone's own microphone (at the bottom edge); the headphone mic isn't used.")
                tip("Your callsign goes out automatically", "SkipZone Comms sends it at the end of every over, like FreeDV.")
            }
        }
        .navigationTitle("Radio setup tips")   // CHANGED 2026-11-29 (Sal): was "Radio tips"
        .navigationBarTitleDisplayMode(.inline)
    }

    /// ADDED 2026-11-29: which side of the radio a setting affects.
    enum SettingSide { case tx, rx, both }

    private func sideIcon(_ side: SettingSide) -> String {
        switch side {
        case .tx: return "arrow.up.circle.fill"
        case .rx: return "arrow.down.circle.fill"
        case .both: return "arrow.up.arrow.down.circle.fill"
        }
    }

    private func sideColor(_ side: SettingSide) -> Color {
        switch side {
        case .tx: return .red
        case .rx: return .green
        case .both: return .blue
        }
    }

    private func sideName(_ side: SettingSide) -> String {
        switch side {
        case .tx: return "TX"
        case .rx: return "RX"
        case .both: return "TX + RX"
        }
    }

    private func tagLabel(_ side: SettingSide) -> some View {
        Label(sideName(side), systemImage: sideIcon(side))
            .foregroundStyle(sideColor(side))
    }

    /// ADDED 2026-11-29: one radio setting: TX/RX tag, name, value, and why.
    /// CHANGED 2026-11-29: added the side tag (icon + color).
    private func setting(_ name: String, _ value: String, _ note: String, _ side: SettingSide) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: sideIcon(side))
                .font(.title3)
                .foregroundStyle(sideColor(side))
                .accessibilityLabel(sideName(side))
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.headline)
                // Text(value).font(.subheadline.monospaced()).foregroundStyle(.orange)
                // CHANGED 2026-12-03 (Sal, polish #3): regular semibold font, single spaces (no typewriter wrap)
                Text(value.split(separator: " ", omittingEmptySubsequences: true).joined(separator: " "))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                Text(note).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func tip(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.headline)
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    NavigationStack { RadioTipsView() }
}
