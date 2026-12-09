//
//  CommsCards.swift
//  SkipZone Comms: top of the COMMS screen (feature D4b, Direction A v2 mockup).
//   - LastHeardCard: big callsign + grid · SNR · time · distance
//   - FrequencyTile: your dial frequency, sideband and band; tap for the quick reference
//   - FrequencySheet: FreeDV HF calling frequencies + VHF/UHF calling frequencies
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Sources for the lists:
//   - HF: FreeDV Reporter "Calling Frequencies" list (Sal's screenshot, 2026-11-24).
//   - VHF/UHF: ARRL calling frequencies (6 m 50.125/52.525, 2 m 144.200/146.520,
//     1.25 m 222.100/223.500, 70 cm 432.100/446.000), checked 2026-11-25.
//  Structs and free functions only.
//

import SwiftUI
import Foundation
import CoreLocation
import AVFAudio   // ADDED 2026-11-25 (D4c): read the current output device for the headphones tile
import AVKit      // ADDED 2026-11-25 (D4c): RoutePickerButton wraps AVRoutePickerView

// MARK: - Data

struct QuickFrequency: Identifiable {
    var id: String { band + mhz }
    let band: String
    let mhz: String          // as typed on the Station tab, e.g. "14.236"
    let mode: String         // USB / LSB / FM
    let note: String
    let selectable: Bool     // FM calling channels are reference only (RADE needs SSB)
}

let freedvCallingHF: [QuickFrequency] = [
    QuickFrequency(band: "20 m", mhz: "14.236", mode: "USB", note: "Most used", selectable: true),
    QuickFrequency(band: "20 m", mhz: "14.240", mode: "USB", note: "", selectable: true),
    QuickFrequency(band: "40 m", mhz: "7.177", mode: "LSB", note: "", selectable: true),
    QuickFrequency(band: "40 m", mhz: "7.197", mode: "LSB", note: "", selectable: true),
    QuickFrequency(band: "40 m", mhz: "7.1815", mode: "LSB", note: "US net", selectable: true),
    QuickFrequency(band: "80 m", mhz: "3.625", mode: "LSB", note: "", selectable: true),
    QuickFrequency(band: "80 m", mhz: "3.643", mode: "LSB", note: "", selectable: true),
    QuickFrequency(band: "80 m", mhz: "3.693", mode: "LSB", note: "", selectable: true),
    QuickFrequency(band: "80 m", mhz: "3.697", mode: "LSB", note: "", selectable: true),
    QuickFrequency(band: "80 m", mhz: "3.803", mode: "LSB", note: "", selectable: true),
    QuickFrequency(band: "160 m", mhz: "1.870", mode: "LSB", note: "", selectable: true),
    QuickFrequency(band: "60 m", mhz: "5.4035", mode: "USB", note: "Channel", selectable: true),
    QuickFrequency(band: "60 m", mhz: "5.3685", mode: "USB", note: "Channel", selectable: true),
    QuickFrequency(band: "17 m", mhz: "18.118", mode: "USB", note: "", selectable: true),
    QuickFrequency(band: "15 m", mhz: "21.313", mode: "USB", note: "", selectable: true),
    QuickFrequency(band: "12 m", mhz: "24.933", mode: "USB", note: "", selectable: true),
    QuickFrequency(band: "10 m", mhz: "28.330", mode: "USB", note: "", selectable: true),
    QuickFrequency(band: "10 m", mhz: "28.720", mode: "USB", note: "", selectable: true),
]

let vhfUhfCalling: [QuickFrequency] = [
    QuickFrequency(band: "6 m", mhz: "50.125", mode: "USB", note: "SSB calling", selectable: true),
    QuickFrequency(band: "6 m", mhz: "52.525", mode: "FM", note: "FM calling", selectable: false),
    QuickFrequency(band: "2 m", mhz: "144.200", mode: "USB", note: "SSB calling", selectable: true),
    QuickFrequency(band: "2 m", mhz: "146.520", mode: "FM", note: "FM calling", selectable: false),
    QuickFrequency(band: "1.25 m", mhz: "222.100", mode: "USB", note: "SSB calling", selectable: true),
    QuickFrequency(band: "1.25 m", mhz: "223.500", mode: "FM", note: "FM calling", selectable: false),
    QuickFrequency(band: "70 cm", mhz: "432.100", mode: "USB", note: "SSB calling", selectable: true),
    QuickFrequency(band: "70 cm", mhz: "446.000", mode: "FM", note: "FM calling", selectable: false),
]

// MARK: - Helpers

/// "14.236" → 14_236_000. nil if it isn't a number.
func mhzTextToHz(_ text: String) -> UInt64? {
    guard let mhz = Double(text.trimmingCharacters(in: .whitespaces)), mhz > 0 else { return nil }
    return UInt64((mhz * 1_000_000).rounded())
}

/// FreeDV follows the SSB habit: LSB below 10 MHz, USB above. 60 m is USB by rule.
func sidebandFor(hz: UInt64) -> String {
    if hz >= 5_330_000 && hz <= 5_410_000 { return "USB" }
    return hz < 10_000_000 ? "LSB" : "USB"
}

/// HF bands from the map's list, plus the VHF/UHF bands the sheet offers.
func quickBandName(hz: UInt64) -> String? {
    if let hf = bandName(for: hz) { return hf }
    switch hz {
    case 50_000_000...54_000_000: return "6 m"
    case 144_000_000...148_000_000: return "2 m"
    case 222_000_000...225_000_000: return "1.25 m"
    case 420_000_000...450_000_000: return "70 cm"
    default: return nil
    }
}

/// Grid for a callsign: a live FreeDV Reporter station first, then the callsign → grid memory.
func gridForCallsign(_ callsign: String) -> String? {
    let cs = callsign.uppercased()
    if let s = readReporterStations().first(where: { $0.callsign.uppercased() == cs && !$0.grid.isEmpty }) {
        return s.grid
    }
    return rememberedGrid(callsign: cs)
}

/// Great-circle distance between two grid squares (their centers), in meters.
func distanceMeters(fromGrid a: String, toGrid b: String) -> Double? {
    guard let p = gridCenter(a), let q = gridCenter(b) else { return nil }
    return CLLocation(latitude: p.latitude, longitude: p.longitude)
        .distance(from: CLLocation(latitude: q.latitude, longitude: q.longitude))
}

// MARK: - Last heard card

struct LastHeardCard: View {
    let callsign: String
    let snrDb: Float
    let time: Date?
    let myGrid: String
    let timeShowUTC: Bool
    let unitsMetric: Bool
    var onLog: (() -> Void)? = nil      // ADDED 2026-11-25 (D6a): LOG button
    var onTap: (() -> Void)? = nil      // ADDED 2026-11-25 (D7b): tap the callsign for details

    var body: some View {
        // CHANGED 2026-11-25 (D6a): wrapped in an HStack to add the LOG button on the right
        HStack(alignment: .center, spacing: 12) {
            // CHANGED 2026-11-25 (D7b): the callsign side is tappable (opens the callsign sheet)
            if !callsign.isEmpty, let onTap {
                Button { onTap() } label: { lastHeardText.contentShape(Rectangle()) }
                    .buttonStyle(.plain)
                    .accessibilityHint("Shows details about this callsign")
            } else {
                lastHeardText
            }
            if !callsign.isEmpty, let onLog {
                Button {
                    onLog()
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: "plus.rectangle.on.rectangle")
                            .font(.title3)
                        Text("LOG").font(.caption.weight(.bold)).tracking(1)
                    }
                    .foregroundStyle(.orange)
                    .frame(width: 64, height: 64)
                    .background(RoundedRectangle(cornerRadius: 10).stroke(Color.orange.opacity(0.6), lineWidth: 1.5))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Log this contact")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var lastHeardText: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("LAST HEARD")
                .font(.caption.weight(.semibold))
                .tracking(1.5)
                .foregroundStyle(.secondary)
            if callsign.isEmpty {
                Text("Nothing decoded yet")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("Callsigns show up here at the end of each over.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(callsign)
                    .font(.system(size: 34, weight: .bold, design: .monospaced))
                    .foregroundStyle(.orange)
                // ADDED 2026-11-25 (D7a): flag + country code + DXCC entity name (offline, cty.dat)
                if let country = callsignCountry(callsign) {
                    HStack(spacing: 6) {
                        Text("\(country.flag) \(country.code)")
                            .font(.caption.monospaced().weight(.bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.secondary.opacity(0.4)))
                        // CHANGED 2026-11-25 (D7b): "Peter · Melbourne" when the online lookup knows them
                        Text(placeText(countryName: country.name))
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                }
                Text(detailLine)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // (padding + background moved to body in D6a)
    }

    /// ADDED 2026-11-25 (D7b): "Peter · Melbourne", "Peter · Australia", or just "Australia".
    private func placeText(countryName: String) -> String {
        guard let info = cachedCallsignInfo(callsign) else { return countryName }
        let place = info.location.isEmpty ? countryName : info.location
        return info.name.isEmpty ? place : "\(info.name) · \(place)"
    }

    /// "QF22 · +12 dB · 2:05 PM · 7,850 mi" (parts are skipped when unknown).
    private var detailLine: String {
        var parts: [String] = []
        let grid = gridForCallsign(callsign)
        if let grid { parts.append(grid) }
        parts.append(String(format: "%+.0f dB", Double(snrDb)))
        if let time { parts.append(formatClock(time, utc: timeShowUTC)) }
        if let grid, let m = distanceMeters(fromGrid: myGrid, toGrid: grid) {
            parts.append(formatDistance(meters: m, metric: unitsMetric))
        }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Frequency tile

struct FrequencyTile: View {
    @AppStorage("stationFrequencyMHz") private var frequencyMHz = "14.236"
    @State private var showSheet = false

    var body: some View {
        Button {
            showSheet = true
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text("FREQUENCY ▾")
                    .font(.caption.weight(.semibold))
                    .tracking(1.5)
                    .foregroundStyle(.secondary)
                Text(frequencyMHz.isEmpty ? "--" : frequencyMHz)
                    .font(.system(.title2, design: .monospaced).weight(.bold))
                    .foregroundStyle(.primary)
                Text(subLine)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            // CHANGED 2026-11-25 (D4c): fill the height so it matches the headphones tile beside it
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding()
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showSheet) {
            FrequencySheet()
        }
    }

    private var subLine: String {
        guard let hz = mhzTextToHz(frequencyMHz) else { return "Tap to choose" }
        let band = quickBandName(hz: hz).map { " · \($0)" } ?? ""
        return "MHz · " + sidebandFor(hz: hz) + band
    }
}

// MARK: - Headphones tile (ADDED 2026-11-25, D4c)

/// SF Symbol for the current speech output (AirPods, headphones, speaker, or a cable = radio).
func currentOutputIcon() -> String {
    guard let p = AVAudioSession.sharedInstance().currentRoute.outputs.first else { return "speaker.slash" }
    switch p.portType {
    case .bluetoothA2DP, .bluetoothHFP, .bluetoothLE:
        let n = p.portName.lowercased()
        if n.contains("airpods max") { return "airpodsmax" }
        if n.contains("airpods pro") { return "airpodspro" }
        if n.contains("airpods") { return "airpods" }
        return "headphones"
    case .builtInSpeaker: return "speaker.wave.2.fill"
    case .builtInReceiver: return "iphone"
    case .headphones, .usbAudio, .lineOut: return "cable.connector"   // the radio shows up like this
    case .airPlay: return "airplayaudio"
    case .carAudio: return "car"
    default: return "hifispeaker"
    }
}

// ADDED 2026-12-03 (Sal): open Apple's audio picker from code, so the whole tile (and a row in
// Settings) can act as the button. AVRoutePickerView has no public "present" call, so this presses
// the picker's own internal button. HYPOTHESIS until tested on the iPhone; the visible corner icon
// stays as the fallback. One hidden picker is kept in the window and reused.
@MainActor private var routePickerHost: AVRoutePickerView? = nil

@MainActor func openRoutePicker() {
    let window = UIApplication.shared.connectedScenes
        .compactMap { ($0 as? UIWindowScene)?.keyWindow }
        .first
    guard let window else { return }
    if routePickerHost == nil || routePickerHost?.window == nil {
        let p = AVRoutePickerView(frame: CGRect(x: window.bounds.midX, y: window.bounds.midY, width: 1, height: 1))
        p.prioritizesVideoDevices = false
        p.tintColor = .clear
        p.isUserInteractionEnabled = false   // never catches a stray touch; we press it from code only
        window.addSubview(p)
        routePickerHost = p
    }
    guard let p = routePickerHost, let button = firstButton(in: p) else { return }
    button.sendActions(for: .touchUpInside)
}

@MainActor private func firstButton(in view: UIView) -> UIButton? {
    for sub in view.subviews {
        if let b = sub as? UIButton { return b }
        if let b = firstButton(in: sub) { return b }
    }
    return nil
}

// MARK: - Radio takeover banner (ADDED 2026-12-07, Sal)

/// Shown on COMMS when the radio grabbed the audio (for example after turning it off and on).
/// Solid orange with white text, and a slow throb (grow + glow) so it can't be missed.
/// With Reduce Motion on (Settings > Accessibility), it stays still.
struct RadioTakeoverBanner: View {
    let onTap: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 10) {
                Image(systemName: "headphones")
                    .font(.title3.bold())
                VStack(alignment: .leading, spacing: 2) {
                    Text("The radio took over the audio")
                        .font(.subheadline.bold())
                    Text("Tap to pick your headphones.")
                        .font(.footnote)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.footnote.bold())
            }
            .foregroundStyle(.white)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.orange))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .phaseAnimator(reduceMotion ? [false] : [false, true]) { banner, on in
            banner
                .scaleEffect(on ? 1.03 : 1.0)
                .shadow(color: Color.orange.opacity(on ? 0.8 : 0), radius: on ? 12 : 0)
                .opacity(on ? 1.0 : 0.85)
        } animation: { _ in .easeInOut(duration: 0.8) }
        .accessibilityLabel("The radio took over the audio. Tap to pick your headphones.")
    }
}

/// "LISTENING ON / Bose NC 700 / Connected". Tap anywhere to open Apple's audio picker.
/// The safety mute itself is unchanged (LiveRxView + LiveRxBackground); this only shows it.
struct HeadphonesTile: View {
    let name: String
    let ok: Bool
    let icon: String
    var transmitting: Bool = false   // ADDED 2026-12-09 (Sal): during an over the radio owns the audio; say so in red

    var body: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 2) {
                // Text("LISTENING ON")
                Text(transmitting ? "TRANSMITTING TO" : "LISTENING ON")   // CHANGED 2026-12-09 (Sal)
                    .font(.caption.weight(.semibold))
                    .tracking(1.5)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)                 // ADDED 2026-12-03 (Sal, polish #5): keep clear of the picker icon
                    .minimumScaleFactor(0.8)
                    .padding(.trailing, 36)
                HStack(spacing: 6) {
                    Image(systemName: icon)
                    Text(name.isEmpty ? "--" : name)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .font(.headline)
                // CHANGED 2026-11-27 (Sal): one word so the layout doesn't jump when muted
                // (was "Muted: output is the radio. Tap to pick headphones.", lineLimit 3)
                // Text(ok ? "Connected" : "Muted")
                //     .font(.footnote)
                //     .foregroundStyle(ok ? Color.green : Color.orange)
                //     .lineLimit(1)
                // CHANGED 2026-12-09 (Sal): "On the air" in red while transmitting, instead of an orange "Muted"
                Text(transmitting ? "On the air" : (ok ? "Connected" : "Muted"))
                    .font(.footnote)
                    .foregroundStyle(transmitting ? Color.red : (ok ? Color.green : Color.orange))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding()
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            // ADDED 2026-12-03 (Sal): the whole tile is a button that opens the audio picker
            .contentShape(RoundedRectangle(cornerRadius: 12))
            .onTapGesture { openRoutePicker() }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityHint("Opens the list of headphones and speakers")
            // CHANGED 2026-11-29: a VISIBLE route picker icon in the corner (Apple's supported way to
            // open the picker). The near-invisible full-tile overlay stopped responding (Sal, 2026-11-29).
            .overlay(alignment: .topTrailing) {
                RoutePickerButton()
                    .frame(width: 40, height: 40)
                    .padding(4)
                    .accessibilityLabel("Choose headphones")
            }

            // Before 2026-11-29: Apple's route picker stretched over the tile at near-zero opacity:
            // RoutePickerButton()
            //     .opacity(0.02)
        }
    }
}

// MARK: - PTT button (ADDED 2026-11-25, D5)

/// ADDED 2026-11-27 (TX-2b)
enum PTTState { case idle, starting, transmitting, ending }

/// ADDED 2026-12-03 (Sal): "Tap to talk" setting (Settings > Transmit). Off = press and hold (default).
let kPttTapToggle = "pttTapToggle"

/// Big "HOLD TO TALK" button. Shown now so the COMMS layout is final; disabled until
/// transmit is built (Phase 2). When enabled later, press/release will key and unkey.
struct PTTButton: View {
    let callsign: String
    let enabled: Bool
    // ADDED 2026-11-27 (TX-2b): live state + press/release callback
    var state: PTTState = .idle
    var disabledReason: String = "Transmit is coming in a future update"
    var onPress: ((Bool) -> Void)? = nil      // true = pressed, false = released
    var tapToggle: Bool = false               // ADDED 2026-12-03 (Sal): tap to start, tap again to stop
    @State private var pressed = false

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: state == .transmitting ? "dot.radiowaves.left.and.right" : "mic.fill")
                .font(.system(size: 30))
            Text(title)
                .font(.title2.weight(.heavy))
                .tracking(4)
            Text(subtitle)
                // .font(.caption.monospaced())
                .font(.footnote)                 // CHANGED 2026-12-03 (Sal, polish #2): normal font, one line
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 12)
                .foregroundStyle(state == .transmitting ? Color.white.opacity(0.85) : Color.secondary)
        }
        .foregroundStyle(state == .transmitting ? Color.white : (enabled ? Color.orange : Color.orange.opacity(0.45)))
        .frame(maxWidth: .infinity)
        // .padding(.vertical, 22)
        .padding(.vertical, 16)   // CHANGED 2026-12-03 (Sal, polish #2): a little shorter
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(state == .transmitting ? Color.red : Color.clear)
        )
        .background(
            RoundedRectangle(cornerRadius: 14)
                .stroke(state == .transmitting ? Color.red : (enabled ? Color.orange : Color.orange.opacity(0.35)), lineWidth: 3)
        )
        .contentShape(Rectangle())
        // ADDED 2026-11-27 (TX-2b): press-and-hold. A zero-distance drag gives us both "down" and "up".
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if tapToggle { return }           // ADDED 2026-12-03: tap mode acts on lift only
                    if !pressed { pressed = true; onPress?(true) }
                }
                .onEnded { _ in
                    // ADDED 2026-12-03 (Sal): tap mode. Idle tap = key up; any other tap = stop (same as releasing).
                    if tapToggle {
                        onPress?(state == .idle)
                        return
                    }
                    pressed = false
                    onPress?(false)
                }
        )
        // CHANGED 2026-12-03: wording follows tap mode
        // .accessibilityLabel("Hold to talk")
        // .accessibilityHint(enabled ? "Press and hold to transmit" : disabledReason)
        .accessibilityLabel(tapToggle ? "Tap to talk" : "Hold to talk")
        .accessibilityHint(enabled ? (tapToggle ? "Tap to start transmitting, tap again to stop" : "Press and hold to transmit") : disabledReason)
        .allowsHitTesting(enabled || state != .idle)
    }

    private var title: String {
        switch state {
        case .idle: return tapToggle ? "TAP TO TALK" : "HOLD TO TALK"   // CHANGED 2026-12-03: tap mode
        case .starting: return "KEYING..."
        case .transmitting: return "TRANSMITTING"
        case .ending: return "SENDING ID..."
        }
    }

    private var subtitle: String {
        if !enabled && state == .idle { return disabledReason }
        switch state {
        case .transmitting: return tapToggle ? "Tap to stop and send \(idCall)" : "Release to send \(idCall)"   // CHANGED 2026-12-03: tap mode
        // case .ending: return "End of over + tail, then back to receive"
        // default: return "PTT: radio VOX · ID \(idCall) at end of over"
        // CHANGED 2026-12-03 (Sal, polish #2): short, plain, one line
        case .ending: return "Sending \(idCall), then back to listening"
        default: return "\(idCall) is sent when you stop"
        }
    }

    // private var idCall: String { callsign.isEmpty ? "your callsign" : callsign.uppercased() }
    private var idCall: String { callsign.isEmpty ? "Your callsign" : callsign.uppercased() }   // CHANGED 2026-12-03: starts the subtitle now
}

// MARK: - Quick-reference sheet

struct FrequencySheet: View {
    @AppStorage("stationFrequencyMHz") private var frequencyMHz = "14.236"
    @Environment(\.dismiss) private var dismiss
    // ADDED 2026-11-25 (Sal): type your own frequency; band + sideband worked out live.
    @State private var customMHz = ""
    @FocusState private var typing: Bool

    var body: some View {
        NavigationStack {
            List {
                // ADDED 2026-11-25 (Sal): your own frequency comes first
                Section {
                    HStack {
                        TextField("e.g. 14.2365", text: $customMHz)
                            .keyboardType(.decimalPad)
                            .focused($typing)
                            .font(.title3.monospaced())
                        Text("MHz").foregroundStyle(.secondary)
                    }
                    Text(customHint)
                        .font(.footnote)
                        .foregroundStyle(customIsHam ? Color.secondary : Color.orange)
                    // Button {
                    //     useCustom()
                    // } label: {
                    //     Label("Use this frequency", systemImage: "checkmark.circle.fill")
                    // }
                    // .disabled(customHz == nil)
                    // CHANGED 2026-12-03 (Sal): a real filled button that names the number
                    Button {
                        useCustom()
                    } label: {
                        Text(customButtonTitle)
                            .bold()
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(customHz == nil)
                } header: {
                    // Text("Your frequency")
                    Text("Type any frequency")   // CHANGED 2026-12-03 (Sal)
                } footer: {
                    // Text("Type the frequency your radio shows. The calling frequencies below are common meeting spots, not rules; use any frequency your license allows.")
                    Text("Or tap a FreeDV calling frequency below. They're common meeting spots, not rules; use any frequency your license allows.")   // CHANGED 2026-12-03 (Sal)
                }

                Section {
                    // ForEach(freedvCallingHF) { row($0) }
                    // CHANGED 2026-12-03 (Sal): strict low to high by frequency (the list data is unchanged)
                    ForEach(freedvCallingHF.sorted { (mhzTextToHz($0.mhz) ?? 0) < (mhzTextToHz($1.mhz) ?? 0) }) { q in
                        row(q)
                            .listRowBackground(q.note == "Most used" ? Color.blue.opacity(0.12) : nil)   // ADDED 2026-12-03 (Sal): highlight 14.236
                    }
                } header: {
                    Text("FreeDV calling frequencies (HF)")
                } footer: {
                    // Text("FreeDV uses LSB below 10 MHz (60 m is USB) and USB above. Set your radio to match.")
                    // CHANGED 2026-12-03 (Sal): sideband rule by frequency only, never mixed with band names
                    Text("FreeDV uses LSB below 10 MHz and USB above. The channels near 5.3 MHz use USB. Set your radio to match.")
                }
                Section {
                    ForEach(vhfUhfCalling) { row($0) }
                } header: {
                    Text("VHF / UHF calling (US band plan)")
                } footer: {
                    // CHANGED 2026-12-03: header above is now "Type any frequency"
                    Text("RADE needs SSB, so FM calling channels are shown for reference only. For any other frequency, type it at the top of this list or in Settings.")
                }
            }
            .navigationTitle("Frequencies")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                // ADDED 2026-11-25: the number pad has no return key
                ToolbarItemGroup(placement: .keyboard) {
                    // ADDED 2026-12-03 (Sal): "Use" right on the keyboard bar (the keyboard can hide the main button)
                    Button("Use") { useCustom() }
                        .disabled(customHz == nil)
                    Spacer()
                    Button("Done") { typing = false }.bold()
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear { customMHz = frequencyMHz }   // ADDED 2026-11-25: start from the current frequency
        }
    }

    // MARK: Your own frequency (ADDED 2026-11-25)

    /// Accepts "14.2365" or "14,2365" (comma decimal keyboards).
    private var customHz: UInt64? {
        mhzTextToHz(customMHz.replacingOccurrences(of: ",", with: "."))
    }

    private var customIsHam: Bool {
        guard let hz = customHz else { return true }
        return quickBandName(hz: hz) != nil
    }

    /// "20 m · USB" live, or a gentle warning when it isn't in a ham band we know.
    private var customHint: String {
        guard let hz = customHz else { return "Band and sideband show here as you type." }
        if let band = quickBandName(hz: hz) {
            return "\(band) · \(sidebandFor(hz: hz))"
        }
        return "Not inside a ham band this app knows (160 m to 70 cm). Double-check the number."
    }

    /// ADDED 2026-12-03 (Sal): "Use 14.236 MHz" as you type; "Type a frequency first" when empty/invalid.
    private var customButtonTitle: String {
        guard customHz != nil else { return "Type a frequency first" }
        let text = customMHz.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
        return "Use \(text) MHz"
    }

    private func useCustom() {
        guard let hz = customHz else { return }
        let text = customMHz.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
        frequencyMHz = text
        reporterSetFrequency(hz: hz)
        typing = false
        dismiss()
    }

    private func row(_ q: QuickFrequency) -> some View {
        Button {
            choose(q)
        } label: {
            HStack(spacing: 10) {
                // CHANGED 2026-12-03 (Sal): band, frequency and sideband never wrap (large text sizes);
                // the note on the right wraps instead. Old lines:
                // Text(q.band).bold().frame(width: 58, alignment: .leading)
                // Text(q.mhz).font(.body.monospacedDigit()).bold()
                // Text(q.mode).foregroundStyle(.secondary)
                Text(q.band).bold().frame(minWidth: 58, alignment: .leading)
                    .lineLimit(1).fixedSize()
                Text(q.mhz).font(.body.monospacedDigit()).bold()
                    .lineLimit(1).fixedSize()
                Text(q.mode).foregroundStyle(.secondary)
                    .lineLimit(1).fixedSize()
                Spacer(minLength: 4)
                if !q.note.isEmpty {
                    // Text(q.note).font(.caption).foregroundStyle(.secondary)
                    // CHANGED 2026-12-03 (Sal): "Most used" in bold blue so 14.236 stands out
                    Text(q.note).font(q.note == "Most used" ? .caption.bold() : .caption)
                        .foregroundStyle(q.note == "Most used" ? Color.blue : Color.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.trailing)   // CHANGED 2026-12-03: this column wraps
                }
                if isCurrent(q) {
                    Image(systemName: "checkmark").foregroundStyle(.blue)
                }
            }
            .foregroundStyle(q.selectable ? Color.primary : Color.secondary)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!q.selectable)
    }

    private func isCurrent(_ q: QuickFrequency) -> Bool {
        guard let a = mhzTextToHz(frequencyMHz), let b = mhzTextToHz(q.mhz) else { return false }
        return a == b
    }

    /// Same effect as typing it on the Station tab: saves it and tells FreeDV Reporter.
    private func choose(_ q: QuickFrequency) {
        frequencyMHz = q.mhz
        if let hz = mhzTextToHz(q.mhz) { reporterSetFrequency(hz: hz) }
        dismiss()
    }
}
