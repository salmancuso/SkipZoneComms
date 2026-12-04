# SkipZone Comms handoff.md
Session: 5 (2026-11-30 to 2026-12-03, "Small loose ends" chat; Session 6 step 1 also done in this chat). Next chat = Session 6, starting at step 2.
Date: 2026-12-03 (rewrite 58; previous version saved as backup/handoff-20261203-before-rewrite58.md)
**Polish batch 1: Cmd+B clean, VERIFIED on iPhone 2026-12-03** (COMMS title + status pill + PTT subtitle: Sal "Love it."; Station labels, Radio tips font, Log time-only: "Yes"). Commit + push next. User guide Quick start de-dup not separately checked (low risk).
**Session 6 step 2 (User guide screen) DONE, VERIFIED, committed + pushed b69be50.**
**MILESTONE 2026-12-03: K0PFX (Melvyn L Whitten, EM48sr, 1,709 mi) decoded over the air on 60 m (5.3685 USB, QMX), +12 dB, callsign + HamQTH/callook lookup + flag + distance all filled in automatically.** (Receive end to end on a real station. Two-way contact still to do.)
**Session 6 step 3, polish batch 1 CODED 2026-12-03 (Sal: "Do all five."), not built yet:**
1. COMMS: title "SkipZone Comms" now .title2.bold() (was largeTitle); NEW statusPill right under Start/Stop (dot green SYNC / orange Searching... / gray Idle, SNR when in sync, "In -49.6 dBFS" on the right when running, tuning warning below); old statusStrip call commented out (view kept, unused).
2. PTTButton subtitle: normal .footnote, 1 line (minimumScaleFactor 0.8), idle "W6SAL is sent when you stop", ending "Sending W6SAL, then back to listening"; vertical padding 22 → 16; idCall empty = "Your callsign".
3. RadioTipsView setting value: .subheadline.weight(.semibold) orange (was monospaced), multiple spaces collapsed.
4. Settings > Station: LabeledContent "Callsign" / "Grid square" with trailing fields (placeholders "e.g. W6SAL" / "e.g. CM97bg"); TX audio level readout 1 line (minimumScaleFactor 0.75).
5. HeadphonesTile "LISTENING ON" header lineLimit 1 + trailing padding 36 (clear of the picker icon); LogView row time uses NEW formatTimeOnly (DisplayFormat.swift) since the day header shows the date; User guide: Quick start removed from the Getting started list (only the Start here card), still first in allGuideTopics for Next, and shown in search results when it matches.
Backups: LiveRxView-20261203d, CommsCards-20261203f, RadioTipsView-20261203b, StationView-20261203h, LogView-20261203, DisplayFormat-20261203, UserGuideView-20261203.
ANSWERED (Sal, 2026-12-03): his +5 dB was left from testing. "I think everybody should discover what works for them." So 0 dB stays as the STARTING point in the app, tips and guide (watch ALC, adjust); no single "right" number is promised. No code change needed.
Phase: 2 (Transmit) DONE on the bench. Session 6 step 1 (text-fix pass) DONE and committed (7ea065b). **First push to GitHub DONE 2026-12-03** (main → origin/main, github.com:salmancuso/SkipZoneComms, through 7ea065b).
Prompts since last update: 0 (rewrite 58, 2026-12-03: polish batch 1 verified on iPhone)

## Update Rule (read first)
- Claude reads this file FIRST at the start of every chat.
- Claude counts Sal's prompts. After every 4th prompt, Claude rewrites this whole file (never a partial diff), resets the counter to 0, and says "handoff.md updated" in one line. Also on "wrap up" / session end.
- Bump the Date each rewrite; bump Session only when a new chat starts.
- If something looks stale or contradictory, flag it under Open Questions; don't guess.
- This file wins over other notes unless Sal says otherwise.
- Dated backups (cp -n, check the name is free) before editing important files. Swift backups: SkipZoneComms/backup/. C helper backups: Spikes/backup/. Handoff/doc backups: backup/.

## Where We Stopped (pick up here) [2026-12-03]
**NOW: Session 6 step 1 (text-fix pass) is DONE: verified on iPhone and COMMITTED 7ea065b (2026-12-03). Next = Session 6 step 2 (User guide screen). Working tree clean except this handoff rewrite.**
**GitHub (2026-12-03):** commits had never been pushed (branch showed "[origin/main: gone]"). Sal ran `git push -u origin main`: first try "Connection to github.com closed by remote host" (repo was 476 loose objects, 0 packs, 3.88 MiB, iCloud-synced); second try succeeded (1.59 MiB, new branch main). From now on: after every commit, `git push`. First step next time: commit + push this handoff rewrite.
History of the pass (for reference):
0. DONE: wrap-up commit 0c635e8 (2026-12-03). Sal then chose to keep going in this chat ("Lets finish this one buddy").
0b. **Text-fix group 1 (decided items):** Settings > Transmit TX caption → "Start at 0 dB on a dummy load and keep the ALC barely moving. That worked on both the QMX and the FT-891."; Transmit footer caption follows mode (tap: "Tap TAP TO TALK on COMMS to transmit, and tap again to stop..."); PTT first-press alert ends "Then tap again." / "Then press and hold again." by mode; LiveTx start message now neutral "Talk now; your callsign goes out when you stop." Backups LiveRxView-20261203b, LiveTx-20261203, StationView-20261203e. **Cmd+B clean.**
0c. **Text-fix group 2 CODED 2026-12-03 (Sal: "Yes, looks good"), not built yet:** (a) Setup welcome "...and talk back."; (b) Setup last button "Finish setup"; (c) COMMS first message "...then tap Start receiving."; (d) after an over, " Back to receive." only when resumeRxAfterTx; (e) Frequencies HF footer "FreeDV uses LSB below 10 MHz and USB above. The channels near 5.3 MHz use USB. Set your radio to match."; (f) Callsign sheet default footer names "Look up names online in Settings > Callsign lookup" + HamQTH hint; (g) Settings Reporter privacy line "the stations you hear"; (h) MAP "1 station shown" singular; (i) "can't read the radio's dial" (no "yet"); (j) presence EQ comments say default OFF. Backups CallsignInfoView-20261203, CommsCards-20261203e, LiveRxView-20261203c, LiveTx-20261203b, MapView-20261203, SetupView-20261203, StationView-20261203f.
   Group 2: **Cmd+B clean** (2026-12-03).
0d. **Text-fix group 3 CODED 2026-12-03 (Sal: "yes"), DecodeTestView.swift only:** subtitle "Diagnostics" + caption "Tools for checking the decoder and transmitter. Use a dummy load for anything that transmits."; share label "...in FreeDV on a computer"; card title "Play a test signal to the radio"; card text "Radio in SSB mode, transmit audio from USB, VOX on."; checklist "...FreeDV Reporter off in any other app using your callsign."; done note uses myCallsign (no hardcoded W6SAL, no Mac); tone note "The radio should have stayed keyed for the full 10 s." Backup DecodeTestView-20261203. NOT done (Sal deferred): test-transmit buttons don't check callsign/setup like PTT (they do refuse if output isn't the radio).
   Group 3: **Cmd+B clean** (2026-12-03).
0f. **Cmd+R test VERIFIED 2026-12-03:** Transmit captions (both modes), Setup welcome + "Finish setup", COMMS first message (bottom line, below Audio), Frequencies HF footer, Diagnostics header + "Play a test signal to the radio" card. MAP singular not testable on demand (one-line change, accepted). **COMMITTED 7ea065b.**
   - Session 6 visual note (from Sal's screenshot): PTT subtitle "PTT: radio VOX · ID W6SAL at end of over" wraps to 2 lines.
1. **Session 6 step 2: User guide screen CODED 2026-12-03** (Sal: "I trust you Claude... do that quickly"), not built yet. NEW FILE UserGuideView.swift: searchable list ("Search the guide"), green "Start here" card (Quick start), 4 groups / 15 topics (Getting started: Quick start, What you need, How the app keys your radio [VOX + tested radios warning], Why RADE gets through [power math + 3 source links]; Using the app: COMMS: listening, Transmitting, MAP, LOG, SETTINGS; Good to know: FreeDV Reporter and privacy, Callsign details, Diagnostics; Help: Troubleshooting, Glossary, A note from Sal). Each topic page: icon + subtitle, blocks (heading/para/bullets/steps/callout/warning/problem/term/link/Radio tips link), "Next" button to the following topic. No classes (structs + enum + free functions). StationView: blue "User guide" card (questionmark.circle.fill) right below Radio setup tips; caption "How every screen works, why RADE gets through, and troubleshooting." Backup StationView-20261203g. docs/User-Guide.md header now says it's the source text for the in-app guide. **Cmd+B clean; VERIFIED on iPhone 2026-12-03 (Sal: "Amazing.").** Keep docs/User-Guide.md and UserGuideView.swift in sync when either changes.
2. Then step 3, visual + flow pass: bring screenshots of every screen (COMMS idle / receiving / transmitting, MAP, LOG, SETTINGS, Radio setup tips, Acknowledgements, Setup flow).

## Session 5 summary (2026-11-30 to 2026-12-03)
Commits: c75e1d1 (Settings rename + Radio setup tips at top), 5f3cef6 (QMX VOX + CAT timeout in tips), 34003e1 (DR-891 tips, tap to talk, headphones tile + Settings, Reporter version/message, Frequencies sheet, Acknowledgements, user guide draft).
- **QMX VOX recorded:** VOX On, Threshold 0, Hold Time 10 (1.0 s). Threshold 0 kept (keys on any audio; "Quiet the iPhone" covers stray sounds). Tips split into 3 rows.
- **QMX CAT timeout:** was 120 s, now Disabled (QRP Labs: disable with VOX; a 120 s radio timeout would also clip the EOO when an over hits the app's 2-minute limit). Bench PTT check clean. Tips row updated.
- **FT-891 keying mystery SOLVED:** radio VOX is OFF (FUNCTION-1) and 16-16 VOX SELECT = MIC. Sal's interface is a **Digirig DR-891** (not a Digirig Mobile); its documented right-channel VOX fallback keys the radio on our stereo TX audio. Tips Connection + Keying rows updated. (Not separately proven by a left-only test; matches every symptom.)
- **Mac Digirig input value dropped:** Sal: "not building for the Mac, just iPhone".
- **Tap to talk** (Settings > Transmit, default off): tap to start, tap to stop; hold mode unchanged; 2-min timeout + leave-COMMS stop apply. Verified on dummy load.
- **Reporter:** Version now "SkipZone Comms" (no number). Message field labeled "Message" with caption. Both verified on qso.freedv.org. RX Callsign "--" is normal for stations not decoding a callsign.
- **Listening On tile:** whole tile opens Apple's audio picker (openRoutePicker presses a hidden AVRoutePickerView's button; corner icon kept as fallback). Verified on iPhone.
- **Settings > Headphones section:** current output + "Choose headphones"; never touches the audio session. Verified.
- **Frequencies sheet:** "Type any frequency", blue "Use <freq> MHz" button, keyboard-bar "Use", no wrapping at large text (note column wraps), HF list sorted low to high, 14.236 highlighted (blue row + bold "Most used"). Verified.
- **Acknowledgements screen** (new AcknowledgementsView.swift): independence statement per Peter's email; thanks David VK5DGR, Peter VK3TPM, Mooneer K6AQ, Walter K5WH + PLT; 6 open-source components with full license text copied from vendor files; data/services credits. Settings > More row + footer "FreeDV RADE by David Rowe VK5DGR and the FreeDV team. Thank you." "Used with permission" removed from cty.dat credits (consistency). Verified.
- **FARGAN re-warm: CLOSED.** We warm FARGAN once per receive session; FreeDV's reference pipeline (freedv-backend RADEReceiveStep.cpp) does the same (reset() clears FIFO + pending features only). No symptom heard.
- **Presence EQ A/B (FreeDV "From Decoder" WAVs):** 20261203-145046 EQ OFF: RMS -23.3 dBFS, peak -3.1, 0% clip, <500 Hz 64%, 0.5-3 kHz 29%. 145202 EQ ON: RMS -23.2, peak -0.8, 0% clip, <500 Hz 48%, 0.5-3 kHz 44%. Both clean, Sal: "They seem fine." Default stays OFF, labeled experimental.
- **User guide drafted:** docs/User-Guide.md (15 sections + note from Sal). Includes the VOX + tested-radios note and the sourced RADE vs SSB power math. Sal's 3 decisions recorded (below).

## Session 6: Front end polish + getting ready to ship
Sal's definition of polish (2026-11-29): "it looks slick, has intuitive flow and people feel empowered to use it."

### Step 1: text-fix pass: DONE 2026-12-03, commit 7ea065b (all items below fixed except the two noted "kept")
- Settings > Transmit caption "QMX: start at +6 dB..." → "Start at 0 dB on a dummy load and keep the ALC barely moving." (DECIDED 2026-12-03)
- Tap-mode wording follows the mode (DECIDED 2026-12-03): PTT first-press alert ("...Then press and hold again."), Transmit caption ("Hold HOLD TO TALK on COMMS to transmit."), start message ("Talk now; release to send your callsign.").
- Setup welcome: "...and soon talk back." (transmit works now).
- "Over sent with W6SAL. Back to receive." shows even when receive was off before the over.
- Setup's last button "Start listening" only closes setup (doesn't start RX).
- COMMS default message says "tap Start"; button says "Start receiving".
- Frequencies HF footer "(60 m is USB)" mixes a band name with the sideband rule; use "the channels near 5.3 MHz use USB".
- Callsign sheet footer "Turn on callsign lookup in Settings" vs toggle "Look up names online"; footer also shows when lookup is on but nothing found.
- Privacy wording differs: Setup "the stations you hear" vs Settings "what you receive".
- MAP status "1 stations shown" (plural).
- "The iPhone can't read the radio's dial yet" ("yet" implies a planned feature).
- Diagnostics developer text: "Decode test (Phase 0)", "TX-1: ...", hardcoded "Did FreeDV on the Mac sync and show W6SAL?", QMX-only and Mac-only prompts.
- Code comment in LiveTx.swift says presence EQ defaults on (code is off). Comment only.
- Kept on purpose: ADIF PROGRAMVERSION "0.1".

### Step 2: User guide screen
- "User guide" tile right below Radio setup tips in Settings (DECIDED 2026-12-03), built from docs/User-Guide.md after the text pass so labels match. Remove the draft review box when it ships.

### Step 3: Visual + flow pass
- Visual: color, type, spacing, PTT button, tiles, waterfall, card styles, dark mode, iPad layout (check the iPad picker popover position; check the Setup screen tile opens the picker).
- Flow: first run → setup → first decode → first transmit; empty states; error messages that say what to do next.

### Step 4: Ship prep
- Original app icon (no FreeDV logo); privacy policy on salmancuso.com; App Store screenshots + description; App Review prep (mic, local network, location usage strings); domain/trademark checks; App Store Connect name reservation; Xcode warnings cleanup (ask first); TestFlight beta (club friends).

### After that
- First on-air two-way RADE contact (better band time, more power or FT-891 on the antenna). Recheck: tail cut-off; Reporter RX callsign after a real decode. Then email Peter Marks VK3TPM for the alternative software listing: https://freedv.org/alternative-freedv-rade-v1-software/

## Phase 2 status (TX) [bench-proven]
- Plan: docs/Phase2-TX-Plan.md (TX-0 → TX-4, safety rules; "Proven on the bench" section).
- TX-0 DONE (ae2dd4e): on-device encoder szc_rade_encode_file.c/.h + EOO callsign via freedv-backend rade_text; 1 s silence after EOO required.
- TX-1 DONE (b0e92be): file + 1 kHz tone to the radio (TxPlayback.swift).
- TX-2a DONE (ec5908f): streaming szc_tx. TX-2b DONE (c7db244): live PTT, "Quiet the iPhone" alert, 2-min timeout, stop on leaving COMMS.
- Mic chain (502ec68), Reporter TX (21ba32d), picker (763113d).
- TX-3 polish DONE: radio tips (c75e1d1, 5f3cef6, 34003e1); tap to talk (34003e1).
- TX-4 first on-air two-way contact: NOT done.
- TX chain: iPhone built-in mic → 16 kHz → 100 Hz low-cut → AGC (-20 dBFS) → -3 dBFS limiter → szc_tx (RADE V1) → TX level (txLevelDb, default 0) → soft limit → hardware-rate stereo → USB → radio VOX / DR-891 keys it → release (or second tap): szc_tx_end (EOO with callsign) + 1 s tail → wait until played → restore RX session.

## RADIO SETTINGS (bench, as of 2026-12-03; mirrored in Radio setup tips)
### QRP Labs QMX mini (USB-C to iPhone)
- Mode USB above 10 MHz, LSB below 10 MHz (channels near 5.3 MHz use USB). Never Digi for RADE.
- **Menu > SSB > Input = USB (NOT Auto).**
- **VOX On, VOX Threshold 0, VOX Hold Time 10 (1.0 s).** Threshold = % of full-scale USB audio; hold = tenths of a second. Optional untested idea: Threshold ~10 only if the QMX ever self-keys.
- **CAT timeout Disabled** (was 120 s).
- TX AGC/EQ in SSB menu: defaults. Receive AGC must stay ON. Defaults: AGC On, Threshold S 8, Slope 80, Noise filter 10, Hang time 80, Smooth samples 50, Recovery 10 dB/s, Sample blocks 2, AGC Display On, 3 dB per bar.
- USB audio 48 kHz 2 ch. If USB audio goes silent: power-cycle, then replug USB.
- Refs: https://qrp-labs.com/qmxp/ssbbeta.html ; https://qrp-labs.com/images/qmx/manuals/operation_1_04_003.pdf ; https://qrp-labs.com/images/qmx/manuals/cat_1_04_001.pdf

### Yaesu FT-891 + Digirig DR-891
- Plain USB (not DATA). 11-05 SSB MIC SELECT = REAR. 16-01 HF SSB PWR = 5 W on the bench (revert after).
- **Keying: the DR-891 keys the radio on right-channel audio** (built-in VOX fallback). FT-891 VOX OFF (FUNCTION-1); 16-16 VOX SELECT = MIC.
- ATT ON when it's the receiver on the bench. Processor / noise reduction off. Dummy load for all TX tests.
- Ref: https://digirig.net/digirig-dr-891-setup-manual/

### FreeDV 2.4.1 on the Mac (reference receiver only; Mac settings out of scope for the app)
- RADEV1. Hamlib FT-891 38400, CAT PTT, "Use USB/LSB instead of DIGU/DIGL", Rig Control "No frequency or mode changes". Speaker Level 0 dB. Reporting OFF during bench tests. Record "From Decoder" to judge voice quality.

### iPhone (SkipZone Comms)
- TX audio level 0 dB on both radios. Mic AGC + limiter ON. Presence EQ OFF. Quiet the iPhone before transmitting.

## Decisions Made (with date)
- 2026-11-14: Name SkipZone Comms ("SkipZone Comms: FreeDV RADE", "Digital voice for HF radio", "Talk through the skip zone."). RADE only. Original icon, no FreeDV logo. Free, no ads.
- 2026-11-15: QMX primary, FT-891 + Digirig second. rade_c (BSD); own build script; vendor/ never modified.
- 2026-11-24: szc_ C prefix; bridging header only szc_*.h; iPhone + iPad, iOS 18.0; bundle com.salvatorepuccimancuso.SkipZoneComms.
- 2026-11-24: Speech muted whenever output is radio-like; radio input never wired to output.
- 2026-11-24: No classes (structs + free functions, serial queues, Mutex/Atomic globals).
- 2026-11-25: UI Direction A; title "SkipZone Comms". Tabs COMMS / MAP / LOG / SETTINGS (renamed from STATION 2026-11-29).
- 2026-11-25: INCLUSIVE AUDIENCE: never write "Scout(s)", "JOTA" or "Jamboree" in the app, docs, store listing, mockups or this file.
- 2026-11-25: Calling frequencies are suggestions; users can type any frequency.
- 2026-11-25: Contact log JSON + Codable; exports UTC; ADIF MODE DIGITALVOICE / SUBMODE FREEDV.
- 2026-11-25: cty.dat bundled with permission from Jim Reisert AD1C (per Sal).
- 2026-11-25: Online lookup = callook.info then HamQTH (password in Keychain).
- 2026-11-27: TX timeout 2 min; built-in iPhone mic first. Keying by radio VOX (no USB serial CAT on iPhone without MFi/DriverKit). Check the radio's TX audio source first on every new radio.
- 2026-11-29: Don't rely on desktop FreeDV settings; fix things on the app's TX side. No EQ with RADE (presence EQ off by default).
- 2026-11-29: Radio wording: frequency OR band, never mixed; sideband rule stated by frequency.
- 2026-11-29: "Radio setup tips" at top of Settings, visually prominent.
- 2026-12-02: Mac-side settings are out of scope (iPhone only).
- 2026-12-03: Separate comprehensive "User guide" tile right below Radio setup tips (Session 6, from docs/User-Guide.md). Must include the VOX + tested-radios note (QMX mini, FT-891 + DR-891) and the RADE vs SSB power math.
- 2026-12-03: TX level advice = start at 0 dB on both radios, then let each operator find what works for their radio (watch ALC). The app never prescribes a final number.
- 2026-12-03: Wired/USB outputs stay muted for decoded speech (safety); document it (Bluetooth or iPhone speaker).
- 2026-12-03: PTT wording follows hold/tap mode. Tap to talk default OFF.
- 2026-12-03: Credits stay consistent (no "used with permission" on any single credit). Reporter version string = "SkipZone Comms" (no number). Independence statement per Peter's request.
- 2026-12-03: HF calling list sorted strictly low to high; 14.236 highlighted.

## App Code Map (SkipZoneComms/SkipZoneComms/, synced folder: new files auto-compile)
- ContentView.swift (tabs, Reporter resume, background loop, setup cover); MyApp.swift.
- LiveRx.swift (receiver, audioSessionQueue, session helpers incl. prepareSessionForPickerBlocking); LiveRxBackground.swift (0.25 s tick: speech mute, Reporter RX reports); LiveRxView.swift (COMMS screen, PTT orchestration incl. tap mode, mic readout, timeout, RoutePickerButton).
- LiveTx.swift (live TX + mic chain). TxPlayback.swift (TX route, file/tone playback, kTxLevelDb).
- TxTest.swift, StreamTest.swift, DecodeTest.swift (speechOutputCheck), DecodeTestView.swift (Diagnostics).
- CommsCards.swift: QuickFrequency lists, FrequencyTile/FrequencySheet (sorted HF, highlight, Use button), openRoutePicker() + HeadphonesTile (whole tile tappable), PTTState/kPttTapToggle/PTTButton (tapToggle), LastHeardCard.
- StationView.swift (= Settings: Radio setup tips card, Station, Radio frequency, Headphones, Transmit incl. Tap to talk, Display, FreeDV Reporter incl. Message, Callsign lookup, More incl. Acknowledgements + footer).
- RadioTipsView.swift, AcknowledgementsView.swift (OpenSourceNotice, LicenseTextView, license texts), SetupView.swift.
- UserGuideView.swift (ADDED 2026-12-03): GuideBlock enum, GuideTopic/GuideSection structs, UserGuideView (searchable list + Start here card), GuideTopicView (blocks + Next button), free helpers (guideBlockView, guideBox, guideMD, guideTopicMatches, nextGuideTopic), content in guideQuickStart / guideSections / allGuideTopics. Source text: docs/User-Guide.md.
- Waterfall.swift, AudioPresets.swift, DisplayFormat.swift, Reporter.swift, StationMap.swift, MapView.swift, MapEffects.swift, Maidenhead.swift, ContactLog.swift, LogView.swift, LogExport.swift, CallsignCountry.swift + cty.dat, CallsignLookup.swift, CallsignInfoView.swift, Keychain.swift.
- Bridging header: szc_rade_decode_file.h, szc_rade_rx_stream.h, szc_callsign.h, szc_rade_encode_file.h, szc_rade_tx_stream.h.
- C helpers: Spikes/ios-build/helpers/. Build `zsh Spikes/ios-build/build-ios.sh` after any helper change, then Cmd+R.
- docs/: Phase0-Audio-Matrix.md, License-Audit-rade_c.md, Phase1-Bench-Test-FT891-to-QMX.md, Phase2-TX-Plan.md, **User-Guide.md** (draft).
- Repo root: "FreeDV for iPhone and iPad.pdf" (Peter Marks VK3TPM's PLT email, 2026-11-14), USER_MANUAL.pdf.

## Settings keys (UserDefaults / @AppStorage)
stationCallsign, stationGrid, stationFrequencyMHz, stationMessage (default "SkipZone Comms (iPhone)"), reportingOn, gridDigits; timeShowUTC, unitsMetric; inputTrimDb, speechVolumeDb, eqBassDb, eqMidDb, eqTrebleDb; commsDetailsOpen, commsAudioOpen; setupComplete, licenseMode, quietAcknowledged; callsignLookupOn, hamqthUsername (password in Keychain "hamqth"); txLevelDb, micAgcOn, micPresenceOn, **pttTapToggle**; mapBand, mapSameFrequency; callsignGridCache.

## Licensing and Credits (Acknowledgements screen BUILT 2026-12-03)
- rade_c (BSD-2, Peter B Marks); RADE modem/API (BSD-style, David Rowe); neural enc/dec (BSD-style, Amazon / Jan Buethe); freedv-backend rade_text + LDPC (BSD-2, Mooneer Salem); Opus/LPCNet/FARGAN (BSD-3 + patent grants, Xiph.Org and contributors); KISS FFT (BSD-3, Mark Borgerding). Full texts in AcknowledgementsView.swift, copied from vendor files.
- Don't copy freedv-backend SocketIoClient.cpp (GPL/LGPL).
- cty.dat: Jim Reisert AD1C. HamQTH ("Data provided by HamQTH.com"), callook.info (FCC data), FreeDV Reporter.
- Lee BX4ACP's RADE_decode (LGPL): nothing copied.

## FreeDV Reporter protocol (short)
wss://qso.freedv.org/socket.io/?EIO=4&transport=websocket; "40{auth}" role report, callsign, grid_square, version "SkipZone Comms" (was "SkipZone Comms 0.1" until 2026-12-03), rx_only false, os, protocol_version 2; events freq_change, tx_report, message_update (sent on each keystroke), rx_report (every 10 s in sync with blank callsign, plus one per decoded callsign). One row per callsign.

## Next Steps (first step only is required)
1. Sal: Cmd+B for text-fix group 2 (see Where We Stopped 0c).
2. Group 3 (Diagnostics text), then one Cmd+R test of groups 1-3, then commit.

## Open Questions (who said what)
- Is the tail cut-off fully gone? (Likely the bench overload; recheck on air.)
- HamQTH setup in onboarding or only Settings? (asked 2026-11-25, unanswered)
- Xcode warnings (pre-existing): LiveRx/LiveTx "Capture of 'rx'/'tx' with non-Sendable type 'OpaquePointer' in a '@Sendable' closure"; Reporter "Result of call to 'withLock' is unused"; TxPlayback "Consider using asynchronous alternative function"; project "Update to recommended settings". Cleanup before ship (ask first).
- Reporter message sends on every keystroke; consider sending on submit/after a pause (not raised by Sal; ask).
- Walter Holmes K5WH's PLT role is inferred from the PLT email list (Sal OK'd the wording on the Acknowledgements screen).
- Lee BX4ACP collaboration; Peter's iPhone dead ends; domain/trademark; repo out of iCloud (still recommended: iCloud slowed the first push). GitHub remote: RESOLVED 2026-12-03 (pushed; main tracks origin/main).

## Environment
- Mac: Apple Silicon MacBook Pro, Xcode 27.2, iPhoneOS 27.2 SDK, FreeDV 2.4.1. iPhone 16 Pro Max "W6SAL" (iOS 27.0.1); iPad.
- Radios: QMX mini, FT-891 + Digirig DR-891, dummy load. Headphones: AirPods Pro, Bose NC 700.
- Repo: ~/Documents/Personal/Sal/programming/SkipZoneComms (main, iCloud-synced). Last commit: 0c635e8 (wrap-up, 2026-12-03). Uncommitted: text-fix groups 1 + 2.

## Gotchas Learned
- Bench overload: two radios inches apart can overload the receiver front end and the computer input → smeared waterfall, missing EOO callsign, clipped tail. Fix: receiver ATT on, computer input gain down, FreeDV Speaker Level 0 dB.
- RADE + EQ: the neural vocoder rebuilds the voice; EQ changes who you sound like. Feed it clean, leveled, natural speech.
- QMX SSB from USB audio: Menu > SSB > Input = USB, not Auto. Check the TX audio source first on any new radio.
- Know the exact interface model: a Digirig DR-891 keys on right-channel audio by itself; a Digirig Mobile does not.
- Cmd+B only builds; Cmd+R installs and relaunches on the iPhone.
- New Terminal windows open in ~ ("not a git repository"): always `cd` into the repo before git commands.
- `git commit` is local only; `git push` sends it to GitHub. Do both. If a push dies with "Connection to github.com closed by remote host" (iCloud-synced repo, loose objects), just run `git push` again; `git gc` packs objects if it keeps happening.
- Stale .git/index.lock: if it's old and 0 bytes and no git is running, `rm .git/index.lock` and retry. Claude uses read-only `git --no-optional-locks status/log` only; Sal runs all writes.
- Some vendor/ and Spikes/ files are iCloud placeholders in Claude's shell ("Resource deadlock avoided"); read them with the Read tool instead.
- A locked screen suspends the app; keep the screen awake while transmitting/testing.
- RADE receivers need ~1 s of audio after the EOO.
- After a .multiRoute TX session, deactivate the session before restoring .playAndRecord or Bluetooth won't come back.
- Invisible overlays (opacity 0.02) over AVRoutePickerView are unreliable. Working pattern: a hidden AVRoutePickerView in the window, pressed from code (openRoutePicker), plus a visible icon fallback.
- SwiftUI `Section("Title")` has no footer; use `Section { } header: { } footer: { }`.
- Reporter: rx_only true makes the site ignore tx_report.
- Member import visibility: every new Swift file imports each module it uses.
- Swift exclusivity: don't read and write the same optional var in one statement.
- AVAudioConverter streaming: pointer flag + .noDataNow.
- Backups: cp -n and check the name is free.
- Web fetch is OFF in this workspace; WebSearch works. Sal runs builds and git.
- Large frequency offsets make RADE lock on shifted carriers: match radios exactly.
- FreeDV Start Modem with Hamlib can flip the FT-891 to DATA: use "No frequency or mode changes".

## Related Project: JS8 Mobile / SkipJS8
- ~/programming/js8-mobile (not mounted). QMX in Digi mode keys on audio automatically; SkipJS8 TX level ~90. Lessons: one serial audio queue; TX stereo at hardware rate; repos out of iCloud.
