//
//  UserGuideView.swift
//  SkipZone Comms
//
//  ADDED 2026-12-03 (Sal): the in-app User guide, built from docs/User-Guide.md.
//  Layout: a searchable list of short topics in four groups, a "Start here" card on top,
//  and a "Next" button at the bottom of every topic so it reads front to back.
//  No classes: plain structs, an enum for content blocks, and free functions.
//

import SwiftUI

// MARK: - Content model

/// One piece of a topic page.
enum GuideBlock {
    case heading(String)
    case para(String)                     // inline markdown: **bold**
    case bullets([String])
    case steps([String])                  // numbered
    case callout(String, String)          // blue box: title, text
    case warning(String, String)          // orange box: title, text
    case problem(String, String)          // troubleshooting: what you see, what to try
    case term(String, String)             // glossary: word, meaning
    case link(String, String)             // title, URL
    case radioTipsLink                    // opens Radio setup tips
}

struct GuideTopic: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color
    let blocks: [GuideBlock]
}

struct GuideSection: Identifiable {
    let id: String
    let title: String
    let topics: [GuideTopic]
}

// MARK: - Screens

struct UserGuideView: View {
    @State private var query = ""

    var body: some View {
        List {
            if query.isEmpty {
                Section {
                    NavigationLink {
                        GuideTopicView(topic: guideQuickStart)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "bolt.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(RoundedRectangle(cornerRadius: 10).fill(Color.green))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Start here").font(.headline)
                                Text("From install to your first decode in about 5 minutes.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                // .listRowBackground(Color.green.opacity(0.12))
                .listRowBackground(cardTint(.systemGreen))   // CHANGED 2026-12-07 (Sal, dark mode #2): same tint rule as Settings cards
            } else if guideTopicMatches(guideQuickStart, query) {
                // ADDED 2026-12-03 (Sal, polish #5): Quick start is only in the card now, so show it in search results too
                Section("Getting started") {
                    NavigationLink {
                        GuideTopicView(topic: guideQuickStart)
                    } label: {
                        guideTopicRow(guideQuickStart)
                    }
                }
            }

            ForEach(guideSections) { section in
                let topics = section.topics.filter { guideTopicMatches($0, query) }
                if !topics.isEmpty {
                    Section(section.title) {
                        ForEach(topics) { t in
                            NavigationLink {
                                GuideTopicView(topic: t)
                            } label: {
                                guideTopicRow(t)
                            }
                        }
                    }
                }
            }

            if !query.isEmpty && allGuideTopics.allSatisfy({ !guideTopicMatches($0, query) }) {
                Text("Nothing matches \u{201C}\(query)\u{201D}. Try a simpler word, like radio, muted or log.")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("User guide")
        .searchable(text: $query, prompt: "Search the guide")
    }
}

struct GuideTopicView: View {
    let topic: GuideTopic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: topic.icon)
                        .font(.title2)
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 10).fill(topic.tint))
                    Text(topic.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(topic.blocks.enumerated()), id: \.offset) { _, block in
                    guideBlockView(block)
                }
                if let next = nextGuideTopic(after: topic) {
                    NavigationLink {
                        GuideTopicView(topic: next)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Next").font(.caption).foregroundStyle(.secondary)
                                Text(next.title).font(.headline)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.secondary.opacity(0.12)))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 10)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
        }
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Helpers (free functions)

func guideTopicRow(_ t: GuideTopic) -> some View {
    HStack(spacing: 12) {
        Image(systemName: t.icon)
            .font(.body)
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(RoundedRectangle(cornerRadius: 7).fill(t.tint))
        VStack(alignment: .leading, spacing: 1) {
            Text(t.title)
            Text(t.subtitle).font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// Inline markdown (bold) without turning line breaks into spaces.
func guideMD(_ s: String) -> AttributedString {
    (try? AttributedString(markdown: s, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
        ?? AttributedString(s)
}

@ViewBuilder
func guideBlockView(_ block: GuideBlock) -> some View {
    switch block {
    case .heading(let s):
        Text(s).font(.title3.bold()).padding(.top, 6)
    case .para(let s):
        Text(guideMD(s)).fixedSize(horizontal: false, vertical: true)
    case .bullets(let items):
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\u{2022}").foregroundStyle(.secondary)
                    Text(guideMD(item)).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    case .steps(let items):
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(i + 1)")
                        .font(.footnote.bold())
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(Circle().fill(Color.blue))
                    Text(guideMD(item)).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    case .callout(let title, let text):
        guideBox(title, text, tint: .blue, icon: "info.circle.fill")
    case .warning(let title, let text):
        guideBox(title, text, tint: .orange, icon: "exclamationmark.triangle.fill")
    case .problem(let seen, let fix):
        VStack(alignment: .leading, spacing: 4) {
            Text(seen).bold()
            Text(guideMD(fix)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
    case .term(let word, let meaning):
        VStack(alignment: .leading, spacing: 2) {
            Text(word).bold()
            Text(guideMD(meaning)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    case .link(let title, let url):
        if let u = URL(string: url) {
            Link(destination: u) {
                Label(title, systemImage: "safari").font(.callout)
            }
        }
    case .radioTipsLink:
        NavigationLink {
            RadioTipsView()
        } label: {
            Label("Open Radio setup tips", systemImage: "book.fill")
                .font(.callout.bold())
        }
    }
}

func guideBox(_ title: String, _ text: String, tint: Color, icon: String) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Label(title, systemImage: icon).font(.headline).foregroundStyle(tint)
        Text(guideMD(text)).fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding()
    .background(RoundedRectangle(cornerRadius: 12).fill(tint.opacity(0.12)))
}

/// Plain text of a block, for search.
func guideBlockText(_ b: GuideBlock) -> String {
    switch b {
    case .heading(let s), .para(let s): return s
    case .bullets(let a), .steps(let a): return a.joined(separator: " ")
    case .callout(let a, let b), .warning(let a, let b), .problem(let a, let b),
         .term(let a, let b), .link(let a, let b): return a + " " + b
    case .radioTipsLink: return "radio setup tips"
    }
}

func guideTopicMatches(_ t: GuideTopic, _ query: String) -> Bool {
    let q = query.trimmingCharacters(in: .whitespaces).lowercased()
    if q.isEmpty { return true }
    let all = ([t.title, t.subtitle] + t.blocks.map(guideBlockText)).joined(separator: " ").lowercased()
    return all.contains(q)
}

func nextGuideTopic(after t: GuideTopic) -> GuideTopic? {
    guard let i = allGuideTopics.firstIndex(where: { $0.id == t.id }), i + 1 < allGuideTopics.count else { return nil }
    return allGuideTopics[i + 1]
}

// MARK: - The guide itself

let guideQuickStart = GuideTopic(
    id: "quickstart", title: "Quick start", subtitle: "From install to your first decode in about 5 minutes.",
    icon: "bolt.fill", tint: .green,
    blocks: [
        .steps([
            "**Run setup.** It opens the first time you launch the app: who's operating, your callsign and grid square, radio and headphones, quieting the iPhone, how you talk on the air (into the iPhone, not your headphones), and whether to show up on the map. About 3 minutes.",   // CHANGED 2026-12-07 (Sal): new setup step
            "**Plug in the radio.** Radio (or its interface) into the iPhone's USB-C port.",
            "**Set the radio to SSB.** USB or LSB, never a Digi or Data mode. LSB below 10 MHz, USB above 10 MHz. The channels near 5.3 MHz use USB.",
            "**Tune to a calling frequency.** 14.236 MHz USB during the day, or 7.177 MHz LSB in the evening. Tap the FREQUENCY tile on COMMS and pick the same one so the app knows.",
            "**Pick your headphones.** Tap the LISTENING ON tile and choose Bluetooth headphones (or the iPhone speaker).",
            "**Tap Start receiving.** RADE sounds like a soft hiss on a normal radio and shows on the waterfall as a wide block around 1.5 kHz. When the app locks on, the status strip shows **SYNC** and an SNR."
        ]),
        .callout("No signal yet?", "That's normal; RADE activity comes and goes. Open the MAP tab to see who is transmitting right now, then set your radio and the FREQUENCY tile to match."),
        .radioTipsLink
    ])

let guideSections: [GuideSection] = [
    GuideSection(id: "start", title: "Getting started", topics: [
        // guideQuickStart,   // REMOVED 2026-12-03 (Sal, polish #5): it's already the Start here card (still searchable)
        GuideTopic(
            id: "need", title: "What you need", subtitle: "Phone, radio, cable, headphones, license.",
            icon: "checklist", tint: .blue,
            blocks: [
                .bullets([
                    "An iPhone or iPad with USB-C, on iOS or iPadOS 18 or later.",
                    "An SSB radio with a USB sound card, plugged into the iPhone's USB-C port. Either the radio has USB audio built in (like the QRP Labs QMX) or it uses an interface (like a Digirig).",
                    "**Bluetooth headphones**, or the iPhone's speaker, to hear decoded voice. Wired headphones show Muted; see COMMS: listening.",
                    "**Headphones are for listening only.** When you transmit, you talk into the iPhone's own microphone (at the bottom edge); the headphone mic isn't used.",   // ADDED 2026-12-07 (Sal)
                    "To transmit: an amateur radio license, or a licensed control operator right there with you. Anyone can listen."
                ]),
                .para("SkipZone Comms is free, with no ads and no subscription."),
                .callout("Independent app", "SkipZone Comms is compatible with FreeDV RADE. It is not the official FreeDV app; for that, visit freedv.org. The team behind RADE is thanked in Settings > More > Acknowledgements.")
            ]),
        GuideTopic(
            id: "vox", title: "How the app keys your radio", subtitle: "VOX, and the radios tested so far.",
            icon: "dot.radiowaves.left.and.right", tint: .purple,
            blocks: [
                .para("**SkipZone Comms is built to key your radio with VOX.** The app sends audio to the radio, and the radio's VOX (or its interface's automatic keying on audio) switches it to transmit. The iPhone does not send CAT or PTT commands."),
                .para("That keeps things simple: one USB cable and nothing else. It also means:"),
                .bullets([
                    "Your radio needs VOX, or an interface that keys on audio.",
                    "Anything the iPhone plays can key the radio, so quiet the iPhone before every session (see Transmitting)."
                ]),
                .warning("Tested on two radios so far", "This app has only been tested on the **QRP Labs QMX mini** (USB-C straight to the iPhone) and the **Yaesu FT-891 with a Digirig DR-891**. Other SSB radios with a USB sound card and VOX should work, but haven't been tried yet."),
                .para("On any new radio, check the transmit audio source setting first; it's the most common reason a radio won't transmit. The exact settings for both tested radios are in Radio setup tips."),
                .radioTipsLink
            ]),
        GuideTopic(
            id: "why", title: "Why RADE gets through", subtitle: "How 5 W of RADE can do what 100 W of SSB does.",
            icon: "chart.line.uptrend.xyaxis", tint: .teal,
            blocks: [
                .callout("The short version", "In lab tests, **5 W of RADE does roughly what 100 W of SSB does.** Two separate effects add up to about 14 dB."),
                .heading("A quick decibel primer"),
                .bullets([
                    "**3 dB** = 2 times the power",
                    "**10 dB** = 10 times the power",
                    "**13 dB** = 20 times the power (100 W is 20 times 5 W)"
                ]),
                .heading("1. The receiver hears deeper into the noise (about 9 dB)"),
                .para("RADE uses a neural network on both ends, trained to rebuild speech from a signal buried in noise. In David Rowe's tests, speech recognition software scored what came through: RADE reached a 10% word error rate at **3 dB SNR**, while SSB needed **12 dB SNR**. That's about 9 dB in RADE's favor."),
                .heading("2. More average power for the same peak (about 5 dB)"),
                .para("Your amplifier is limited by peak power. SSB voice is spiky, with a much lower average. RADE sends a steady signal, so for the same peak it puts more average power on the air: roughly another 5 dB."),
                .heading("Adding it up"),
                .para("9 dB + 5 dB = about **14 dB**, about 25 times the power. Going from 5 W to 100 W is 20 times, or 13 dB. In an over-the-air test on a 2,000 km path, RADE also delivered about 5 dB more power to the receiver than SSB from the same amplifier."),
                .warning("Keep me honest", "These numbers come from lab simulations on modeled radio paths, not a promise for every contact. Digital voice has a cliff: SSB fades out gradually, while RADE stays clear and then stops (around -2 dB SNR for RADE V1). Propagation, noise and antennas still matter most."),
                .link("Testing RADE with speech recognition (David Rowe)", "https://freedv.org/david-dec-2024-testing-rade-with-automatic-speech-recognition/"),
                .link("David's FreeDV update, June 2024", "https://freedv.org/davids-freedv-update-june-2024/"),
                .link("RADE: Radio Autoencoder", "https://freedv.org/radio-autoencoder/")
            ])
    ]),

    GuideSection(id: "using", title: "Using the app", topics: [
        GuideTopic(
            id: "comms", title: "COMMS: listening", subtitle: "Tiles, waterfall, Last heard, status and audio.",
            icon: "antenna.radiowaves.left.and.right", tint: .blue,
            blocks: [
                .heading("FREQUENCY tile"),
                .para("Shows the frequency you told the app, with sideband and band. **The app does not tune your radio**; the iPhone can't read the dial, so this is the number you type to match the radio. It's used for the log, FreeDV Reporter and the MAP filter."),
                .bullets([
                    "Tap it to open **Frequencies**. Type any frequency at the top and tap the blue **Use** button, or tap a FreeDV calling frequency below. 14.236 is highlighted as Most used.",
                    "Calling frequencies are common meeting spots, not rules; use any frequency your license allows."
                ]),
                .heading("LISTENING ON tile"),
                .para("Shows where decoded voice plays and either **Connected** (green) or **Muted** (orange). Tap anywhere on the tile to choose headphones. You can also do this in Settings > Headphones."),
                .callout("Why does it say Muted?", "For safety, the app never plays decoded speech into anything that could be the radio. To the iPhone a radio looks like a wired headset, so speech is muted whenever the output is wired, USB or line-out. **Wired headphones, including USB-C ones, show Muted.** Use Bluetooth headphones (paired in the iPhone's Settings app first) or the iPhone speaker."),
                .para("**Headphones are for listening only.** When you transmit, talk into the iPhone's own microphone (at the bottom edge), not your headphones."),   // ADDED 2026-12-07 (Sal)
                .heading("Start receiving"),
                .bullets([
                    "Blue **Start receiving** turns into red **Stop** while running.",
                    "Receive keeps running on every tab; switching to MAP or LOG doesn't stop it.",
                    "The app keeps the screen awake while receiving, because a locked iPhone pauses the app."
                ]),
                .heading("Waterfall"),
                .para("Audio from 0 to 3 kHz scrolling down, with a red line at 1.5 kHz where a RADE signal is centered. A RADE signal is a wide, even block of color around that line."),
                .heading("LAST HEARD"),
                .bullets([
                    "The last callsign decoded, with flag, name and city (if found online), grid, SNR, time and distance.",
                    "**Callsigns appear when an over ends.** RADE sends the callsign in a short end-of-over frame, so you hear the voice first and see the callsign when they stop talking.",
                    "Tap the callsign for details. Tap **LOG** to log the contact, already filled in."
                ]),
                .heading("Status strip and Details"),
                .bullets([
                    "**SYNC** (green dot) and SNR when locked on; **Searching...** while listening; **Idle** when stopped.",
                    "**Input level**: about -47 dBFS is typical band noise. Red (too hot) above -6, orange (very quiet) below -70.",
                    "**Tuning looks off** means good sync with a large offset. Robotic, garbled speech with good SNR usually means the two stations aren't on exactly the same frequency and sideband.",
                    "Tap **Details** for frequency offset, sync, end-of-over frames and dropped samples."
                ]),
                .heading("Audio"),
                .bullets([
                    "**Preset**: Flat, Voice Booster, Clarity, Warm, Easy Listening, Loud & Clear.",
                    "**Radio input** fixes a radio that's too quiet or too hot. It doesn't improve weak-signal copy.",
                    "**Speech volume**, **Bass**, **Mid**, **Treble**. Moving a slider switches the preset to Custom. **Reset audio to flat** undoes it all.",
                    "These only change what you hear, never what you transmit."
                ])
            ]),
        GuideTopic(
            id: "tx", title: "Transmitting", subtitle: "Quiet the iPhone, then hold (or tap) to talk.",
            icon: "mic.fill", tint: .red,
            blocks: [
                .warning("Before every session: quiet the iPhone", "When you transmit, the iPhone's sound goes to the radio. A text alert, keyboard click or lock sound could go out over the air. Turn on **Silent mode** and **Do Not Disturb** (or a Focus), and turn off **keyboard clicks** and **Lock Sound** in Settings > Sounds & Haptics. SkipZone Comms still plays in Silent mode."),
                .heading("Step by step"),
                .steps([
                    "**Check the frequency first.** Make sure it's clear before you call.",
                    "**Check the radio**: SSB (not Data), correct sideband, VOX ready, sensible power. Use a dummy load for your first test.",
                    "**Press and hold HOLD TO TALK** (or tap TAP TO TALK). The button shows KEYING..., then turns red: TRANSMITTING.",
                    "**Talk normally** into the iPhone's own microphone (bottom edge), not your headphones. Under the button, the Mic meter should sit in the green band; red means peaks are too hot.",
                    "**Release** (or tap again). The app sends your callsign and a short tail (SENDING ID...), then goes back to listening."
                ]),
                .para("The first time you press PTT after opening the app, a **Quiet the iPhone first** reminder appears. Tap **Done, let me transmit**, then press again."),
                .heading("Hold or tap"),
                .para("**HOLD TO TALK** is the default. For long overs, turn on **Settings > Transmit > Tap to talk**: tap once to start, tap again to stop."),
                .heading("Automatic safety"),
                .bullets([
                    "**Your callsign is sent at the end of every over.** Nothing to do.",
                    "**2-minute limit**: transmit stops after 2 minutes in both modes, and still sends your callsign.",
                    "**Leaving COMMS stops transmitting** and sends your callsign.",
                    "Receive pauses during your over and comes back afterward if it was on.",
                    "The app won't transmit if the output isn't the radio."
                ]),
                .heading("Why PTT might be greyed out"),
                .bullets([
                    "Set your callsign in Settings to transmit.",
                    "Finish setup (Settings > Run setup again) to transmit.",
                    "Starting receive... (wait a moment)."
                ]),
                .heading("Getting the level right"),
                .bullets([
                    "**TX audio level starts at +5 dB** (Settings > Transmit). Test on a dummy load: dial it back if the ALC is pegged, nudge it up if the radio won't key.",   // CHANGED 2026-12-07 (Sal)
                    "Watch the radio's ALC: barely moving is right. If it's pegged, lower the TX level.",
                    "Leave **Mic AGC + limiter** on. It keeps your voice steady and stops clipping.",
                    "Leave **Voice presence EQ** off unless you're experimenting. RADE rebuilds your voice, and EQ can change how you sound."
                ])
            ]),
        GuideTopic(
            id: "map", title: "MAP", subtitle: "Who's on, who's transmitting, who hears whom.",
            icon: "map.fill", tint: .green,
            blocks: [
                .para("The map shows FreeDV Reporter stations worldwide. **It's empty unless FreeDV Reporter is on** (Settings > FreeDV Reporter)."),
                .bullets([
                    "**Band picker**: All bands, or one HF band from 160 m to 10 m.",
                    "**Same freq as me**: only stations within 3 kHz of the frequency on your FREQUENCY tile.",
                    "**Blue person**: you. **Orange antenna**: other stations. **Red and rippling**: transmitting right now. **Grey ?**: the station you last heard, at its last known spot.",
                    "When any station reports hearing another, a cyan line draws along the path and the SNR flashes at the receiving station.",
                    "Tap a pin for the station's frequency, status, message, software and distance."
                ])
            ]),
        GuideTopic(
            id: "log", title: "LOG", subtitle: "Log contacts and export ADIF or CSV.",
            icon: "list.bullet.rectangle.fill", tint: .indigo,
            blocks: [
                .heading("Adding contacts"),
                .bullets([
                    "**From COMMS**: tap LOG on the Last heard card. Callsign, time, SNR, frequency, band, sideband, their grid (if known) and your station are filled in.",
                    "**By hand**: tap + on the LOG tab. Save stays grey until there's a callsign."
                ]),
                .heading("Managing the log"),
                .bullets([
                    "Contacts are grouped by day. Tap one to edit it.",
                    "**Swipe left to delete. There's no undo**, so export now and then.",
                    "Times are saved in UTC and shown in local time or UTC (Settings > Display)."
                ]),
                .heading("Exporting"),
                .bullets([
                    "Tap **Export**. Choose **ADIF** (logging programs, LoTW, QRZ) or **CSV** (Numbers, Excel, Google Sheets).",
                    "Choose a range: Last day, week, month, year or All time. These are rolling windows; Last week means the last 7 days.",
                    "Tap **Share** for Mail, Files, AirDrop or Messages. Exported times are always UTC. ADIF uses mode DIGITALVOICE, submode FREEDV."
                ])
            ]),
        GuideTopic(
            id: "settings", title: "SETTINGS", subtitle: "Every section, top to bottom.",
            icon: "gearshape.fill", tint: .gray,
            blocks: [
                .bullets([
                    "**Radio setup tips**: exact settings for the QMX and FT-891. Start here with a new radio.",
                    "**User guide**: this guide.",
                    "**Station**: your callsign and grid square. Use GPS for my grid fills the grid in from your location.",
                    "**Radio frequency**: the same number as the FREQUENCY tile. Type what your radio shows.",
                    "**Headphones**: where decoded voice plays, and Choose headphones.",
                    "**Transmit**: PTT method (Radio VOX), Tap to talk, TX audio level, Mic AGC + limiter, Voice presence EQ.",
                    "**Display**: Local or UTC time, miles or kilometers.",
                    "**FreeDV Reporter**: your Message, the on/off switch, and connection status.",
                    "**Callsign lookup**: Look up names online, plus an optional HamQTH login.",
                    "**More**: Diagnostics, Acknowledgements, and Run setup again."
                ])
            ])
    ]),

    GuideSection(id: "know", title: "Good to know", topics: [
        GuideTopic(
            id: "privacy", title: "FreeDV Reporter and privacy", subtitle: "What's shared on qso.freedv.org.",
            icon: "lock.shield.fill", tint: .blue,
            blocks: [
                .para("FreeDV Reporter is optional and off until you turn it on. **When it's on, this is shown publicly on qso.freedv.org:**"),
                .bullets([
                    "your callsign and grid square (a 6-character grid narrows your location to a few kilometers)",
                    "the frequency you set in the app, and your message",
                    "when you're transmitting",
                    "the stations you hear, with SNR"
                ]),
                .heading("Good to know"),
                .bullets([
                    "While you're receiving RADE, the app reports every 10 seconds. Until a callsign is decoded, the site shows -- for RX Callsign; that's normal.",
                    "**The site shows one row per callsign.** Don't report from the FreeDV desktop app and SkipZone Comms with the same callsign at the same time.",
                    "Your Message (Settings > FreeDV Reporter) shows in the Message column, for example your name and town.",
                    "Turning Reporter off also clears the MAP. If it was on when you closed the app, it comes back on next time."
                ])
            ]),
        GuideTopic(
            id: "callsign", title: "Callsign details", subtitle: "Names, locations and where they come from.",
            icon: "person.text.rectangle.fill", tint: .orange,
            blocks: [
                .para("Tap a callsign on the Last heard card for name, city, country, grid, distance and bearing, signal, when you last heard them, and an **Open on QRZ.com** link."),
                .bullets([
                    "**Country and flag** come from cty.dat, built into the app, so they always work, even offline.",
                    "**US callsigns** use callook.info (FCC license data). No account needed.",
                    "**Everyone else** uses HamQTH.com. Make a free account at hamqth.com, enter it in Settings > Callsign lookup, and tap Save and test HamQTH login. Your password is stored in the iPhone Keychain.",
                    "Only names and city/state are shown, never street addresses.",
                    "Results are remembered for 30 days. A not-found is remembered for 1 day, so a new HamQTH login can take up to a day to fill in older callsigns."
                ])
            ]),
        GuideTopic(
            id: "diag", title: "Diagnostics", subtitle: "Test tools for the decoder and transmitter.",
            icon: "stethoscope", tint: .gray,
            blocks: [
                .para("Settings > More > Diagnostics. Opening it stops receive on COMMS."),
                .bullets([
                    "**Decode test recording**: decodes a built-in 60-second RADE recording. If it syncs and plays speech, the decoder works on your device.",
                    "**Stream test**: the same recording, decoded the way live audio is.",
                    "**TX encoder tests**: encodes speech with your callsign and decodes it back on the iPhone, so you can check the transmit side without a radio.",
                    "**Play a test signal to the radio**: a test tone or a RADE file. **Dummy load only.** It asks you to confirm first and stops if you leave the screen."
                ]),
                .para("For safety, test playback never goes to the radio. Unplug the radio before you tap Play.")
            ])
    ]),

    GuideSection(id: "help", title: "Help", topics: [
        GuideTopic(
            id: "trouble", title: "Troubleshooting", subtitle: "What you see, and what to try.",
            icon: "wrench.and.screwdriver.fill", tint: .red,
            blocks: [
                .problem("No radio found", "Plug the radio (or interface) into USB-C. If it was already in, unplug and replug it."),
                .problem("The Listening On tile says Muted", "The output is wired or the radio. Tap the tile and choose Bluetooth headphones or the iPhone speaker."),
                .problem("No audio, waterfall dark", "Check the radio's volume and USB audio settings. Input level below -80 dBFS means little or no audio is arriving."),
                .problem("Input level says too hot", "Lower the radio's output, or the Audio > Radio input slider. With two radios close together on a bench, turn on the receiver's attenuator."),
                .problem("Signal on the waterfall, but no SYNC", "Check the sideband: LSB below 10 MHz, USB above. Make sure the radio isn't in a Data or Digi mode."),
                .problem("SYNC and good SNR, but robotic speech", "The frequencies don't quite match. Both stations need the same dial frequency and sideband."),
                .problem("The audio route changed and the engine stopped", "Tap Stop, then Start receiving."),
                .problem("PTT is greyed out", "Read the line under the button: set your callsign, or finish setup."),
                .problem("Transmitting, but the radio doesn't key", "Check the radio's transmit audio source (QMX: Menu > SSB > Input = USB, not Auto; FT-891: 11-05 SSB MIC SELECT = REAR) and that VOX is set up."),
                .problem("Radio keys, but nobody decodes you", "If ALC is pegged, lower the TX audio level. Ask another station to check your frequency and sideband."),
                .problem("Callsign missing at the end of an over", "The end-of-over frame was lost. Weak signals or receiver overload can do it; on a bench, use the attenuator."),
                .problem("Bluetooth headphones gone after transmitting", "Tap the Listening On tile and pick them again."),
                .problem("The radio took over after turning it off and on", "iOS sends audio to a newly connected USB device. Tap the orange banner on COMMS (or the Listening On tile) and pick your headphones again. Speech stays muted until you do, so nothing goes into the radio."),   // ADDED 2026-12-07 (Sal)
                .problem("MAP is empty", "Turn on FreeDV Reporter in Settings, with a callsign and a valid grid square."),
                .problem("App stopped when the screen locked", "iOS pauses apps on lock. The app keeps the screen awake while it runs; don't lock it by hand mid-session.")
            ]),
        GuideTopic(
            id: "glossary", title: "Glossary", subtitle: "Words you'll see in the app.",
            icon: "character.book.closed.fill", tint: .brown,
            blocks: [
                .term("RADE", "Radio Autoencoder, the FreeDV digital voice mode this app uses (RADE V1). A neural network encodes and decodes speech."),
                .term("FreeDV", "The open-source HF digital voice project behind RADE (freedv.org)."),
                .term("SNR", "Signal-to-noise ratio, in dB. Higher is better."),
                .term("SYNC", "The receiver has locked on to a RADE signal."),
                .term("Over", "One transmission, from keying up to letting go."),
                .term("End of over", "A short frame at the end of every over that carries the callsign."),
                .term("VOX", "Voice-operated transmit. The radio transmits when it hears audio."),
                .term("ALC", "Automatic level control; the radio's meter for too much audio in."),
                .term("dBFS", "Digital audio level relative to full scale. 0 is the maximum."),
                .term("Grid square", "A Maidenhead locator, like CM97 or CM97bg."),
                .term("ADIF", "The standard file format for ham radio logs."),
                .term("Dummy load", "A resistor that takes your transmitter's power without radiating it. Use one for every first test.")
            ]),
        GuideTopic(
            id: "sal", title: "A note from Sal", subtitle: "Why this app exists.",
            icon: "heart.fill", tint: .pink,
            blocks: [
                .para("I built SkipZone Comms because I wanted every ham to be able to hear what RADE can do, with gear that's already in their pocket."),
                .para("It's been tested on exactly two radios on my bench, so if something doesn't work with yours, I want to hear about it. Keep me honest, and I'll keep making it better."),
                .para("Thank you to David Rowe VK5DGR and the FreeDV team for RADE. Full credits are in Settings > More > Acknowledgements."),
                .para("73,\nSal W6SAL")
            ])
    ])
]

// let allGuideTopics: [GuideTopic] = guideSections.flatMap { $0.topics }
// CHANGED 2026-12-03 (Sal, polish #5): Quick start lives only in the Start here card, but stays first for Next
let allGuideTopics: [GuideTopic] = [guideQuickStart] + guideSections.flatMap { $0.topics }

#Preview {
    NavigationStack { UserGuideView() }
}
