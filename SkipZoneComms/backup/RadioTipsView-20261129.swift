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
                tip("Use SSB, not a data or digi mode", "RADE needs USB or LSB: LSB below 10 MHz, USB above (60 m is USB). Single-tone digi modes won't carry it.")
                tip("Set the radio's transmit audio source", "Most radios have a setting for where transmit audio comes from (mic, USB, rear/data jack). Check it first; it's the most common reason a radio won't transmit.")
                tip("Keying", "SkipZone Comms sends audio; the radio's VOX (or auto-keying on audio) switches it to transmit.")
                tip("Keep it clean", "Turn off the radio's speech processor and noise reduction for RADE.")
            }

            Section("QRP Labs QMX") {
                tip("Menu > SSB > Input = USB", "Not \"Auto\". With Auto, the QMX won't transmit USB audio in SSB mode.")
                tip("VOX on", "QMX VOX works with USB audio once SSB Input is USB. QRP Labs suggests turning off the CAT timeout when you use VOX.")
                tip("If audio goes silent", "Power-cycle the QMX, then unplug and replug the USB cable.")
                tip("Receive", "Leave AGC on.")
            }

            Section("Yaesu FT-891 with a Digirig") {
                tip("USB mode, not DATA", "Plain USB keeps the dial frequency honest.")
                tip("Menu 11-05 SSB MIC SELECT = REAR", "Takes transmit audio from the Digirig. Set it back to MIC for voice later.")
                tip("Power", "Start low (menu 16-01) on a dummy load, then raise it for the air.")
            }

            Section("TX audio level (Station > Transmit)") {
                tip("Start at 0 dB", "That worked on both the QMX and the FT-891. Raise it only if your radio won't key or puts out too little power.")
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
                tip("Listen first", "Make sure the frequency is clear before you call.")
                tip("Your callsign goes out automatically", "SkipZone Comms sends it at the end of every over, like FreeDV.")
            }
        }
        .navigationTitle("Radio tips")
        .navigationBarTitleDisplayMode(.inline)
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
