# SkipZone Comms handoff.md
Session: 5 chat, continued 2026-12-07 (Session 6 step 3 work: dark mode + MAP).
Date: 2026-12-09 (rewrite 70; previous version saved as backup/handoff-20261209-before-rewrite70.md)
**"Transmitting to / On the air" tile VERIFIED on iPad 2026-12-09** (Sal's screenshot: TRANSMITTING TO / QMX Transceiver / On the air in red; tap-to-talk subtitle "Tap to stop and send W6SAL"). COMMITTED + PUSHED d823833. Then CODED (Sal: "Yes"), not built: statusPill shows a red dot + "Transmitting" + "Receive resumes when you stop" while pttState != .idle (tuning warning hidden during an over); Start/Stop button .disabled(isStarting || pttState != .idle). Backup LiveRxView-20261209d. VERIFIED on device 2026-12-09 (Sal: "Looks great"). Next: commit + push; then final App Store screenshots (full-res PNGs into marketing/screenshots/raw/iphone and /ipad) and Gemini prompts.
**Screenshot review (2026-12-09, dark mode chosen):** Sal sent iPhone (Settings Transmit, LOG, User guide, MAP Pacific view, Settings top, COMMS Searching) and iPad (User guide, Settings Transmit, Settings top, MAP N. America, COMMS Searching). KEEPERS: both MAPs, both User guides, Settings top. NEEDED: (1) HERO = COMMS in SYNC with a callsign in Last heard (both current COMMS shots say "Searching..." / "Nothing decoded yet"); (2) transmitting (red PTT + mic meter); (3) setup step 5 "How you talk on the air"; (4) LOG redo: current entry is test data "SOMECALLSIGN / Some Dude / VG67tv" (delete it; log 2 or 3 real decodes). 2026-12-09: Sal sent iPad SYNC shot (SNR 11.1 dB, RADE block, -0.4 Hz; no callsign yet, mid-over) = hero candidate, and iPad TRANSMITTING shot. Callsign question CLOSED (Sal has seen it decode). CODED (Sal: "Sure"), not built: HeadphonesTile `transmitting` param; while PTT not idle the tile reads "TRANSMITTING TO" / <radio name> / "On the air" in red (was "LISTENING ON" / "Muted" orange, which looked like a warning). LiveRxView passes pttState != .idle; Setup tile unchanged. Backups CommsCards-20261209, LiveRxView-20261209c. Then re-take the TX screenshots.
Originals must be full resolution: Xcode Take Screenshot PNGs from the Desktop, saved into SkipZoneComms/marketing/screenshots/raw/iphone and /ipad (chat attachments are downscaled).
**NOW (2026-12-09): Session 6 step 4, SHIP PREP, started.** First task: App Store screenshots. Sal captures real screenshots on device via Xcode > Window > Devices and Simulators > Take Screenshot (Simulator can't run a radio). Devices: iPhone 16 Pro Max (native 1320 × 2868 = 6.9" set; Claude resizes to 1206 × 2622 for the 6.3" set, since Apple's page and guides disagree on which iPhone class is required: upload both) and iPad Pro 12.9" M2 (native 2048 × 2732 = accepted 13" size, no framing needed). Plan: Gemini makes only background/hero artwork; Claude composites real screenshots + headline text at exact sizes (AI tools garble text and invent fake UI; Apple wants the real app). First 3 shots = search results: (1) COMMS in SYNC with a callsign in Last heard, (2) MAP, (3) transmitting (red PTT + mic meter).
**Last pushed commit: 1177fde** (2026-12-09, waterfall marker hidden while idle). Working tree clean except this handoff rewrite. Remaining iPad item: screenshot with the Listening On picker open. Still open: waterfall freeze on 7.083 (check input level + "y s received" when it happens).
**2026-12-09: iPad full width + 220 pt waterfall VERIFIED** (Sal: "Yes"). Committed + pushed (Sal, 2026-12-09). Then CODED (Sal: "Lets hide the line now"): Waterfall.swift draws the red 1.5 kHz line only when there's a picture (image != nil). Backup Waterfall-20261209b. VERIFIED 2026-12-09 (Sal: "looks great"). COMMITTED + PUSHED 1177fde.
**2026-12-09:** a5f4a51 pushed (iPad fixes + takeover banner). iPad landscape COMMS screenshot: everything works (tabs move to the top on iPad, Searching pill, Bose connected), but the layout stretches edge to edge: very wide tiles with empty space, full-width PTT, and a short, stretched waterfall (150 pt tall across ~1950 pt). CODED 2026-12-09 (Sal: "Sure"): LiveRxView content .frame(maxWidth: 720) centered; WaterfallView height 220 when horizontalSizeClass == .regular, else 150. Backups LiveRxView-20261209, Waterfall-20261209. **Sal saw it on iPad and REJECTED the width cap** ("I prefer to use the entire screen... looks haphazard and sloppily put together"). Width cap REVERTED (commented out; backup LiveRxView-20261209b). Taller 220 pt waterfall on iPad KEPT (not objected to; confirm). DECISION: on iPad, COMMS uses the full screen width. Still need: screenshot with the Listening On picker open on iPad. Noticed: idle placeholder text "Tap Start receiving to see the band" is crossed by the red 1.5 kHz line (offer: hide the red line while idle).
**Radio-takeover handling CODED 2026-12-07 (Sal: "yes please"), not built yet.** Sal: turning the radio off/on moves Listening On to "QMX Transceiver" (iOS routes output to a newly connected USB device; no public API lets an app pick a Bluetooth A2DP output). LiveRxView refresh(): while PTT idle and >3 s after an over (NEW lastTxEnd), when speech output goes from OK (lastSpeechOK, nil at launch) to not OK → radioTookOver = true; ONE automatic prepareSessionForPickerBlocking() if receive isn't running (HYPOTHESIS: may let the headphones win back; test on bench); NEW orange banner under the tiles "The radio took over the audio. Tap to pick your headphones." → openRoutePicker(); clears when output is OK again. User guide + docs troubleshooting row added. Backups: LiveRxView-20261207c, UserGuideView-20261207e, backup/User-Guide-20261207d.md.
- Bench test 2026-12-07 (iPad, QMX off/on, receive stopped): headphones did NOT come back on their own (auto session-reset hypothesis = no effect); the orange banner appeared (VERIFIED). Sal asked to make it more noticeable → CODED: NEW RadioTakeoverBanner (CommsCards.swift): solid orange, white text "The radio took over the audio" / "Tap to pick your headphones.", headphones icon + chevron, phaseAnimator throb (scale 1.03, orange glow, 0.8 s ease), static when Reduce Motion is on. LiveRxView uses it (old inline banner commented). Backups LiveRxView-20261207d, CommsCards-20261207. **VERIFIED on iPad 2026-12-07** (Sal: "Worked great"). Next: commit + push everything since 8995f05 (waterfall fixes, +5 dB default, takeover banner).
- Answered (Sal asked): "QMX Transceiver" is the USB port name the radio reports to iOS (portName), not hard-coded; other radios/interfaces show their own names.
- Answered (Sal asked): one universal app; every change applies to iPhone and iPad (install each with Cmd+R to that destination).
**iPad check in progress (2026-12-07):** Developer Mode set up on Sal's iPad; app runs on the iPad. Sal found 3 things; fixes CODED 2026-12-07 (Sal: "yes please"), not built yet:
1. Waterfall froze after COMMS → Settings → COMMS (receiver kept running). HYPOTHESIS: the .task polling loop didn't restart. FIX: LiveWaterfallView now a TimelineView(.periodic 0.05 s) + @MainActor cached image (currentWaterfallImage(), rebuilt only when rowCount changes). Old view commented out.
2. Waterfall cleared after every PTT over (CONFIRMED in code: resetLiveState() → resetWaterfall() on the resume restart). FIX: NEW keepWaterfallOnNextStart Atomic<Bool> (LiveRx.swift); resumeReceiveAfterTx sets it before toggleLive(); resetLiveState skips the clear once. LiveRxView imports Synchronization now.
3. TX audio level DEFAULT 0 → +5 dB (Sal: needed +5 on the iPad; "if it is too hot, the users can dial it back"). @AppStorage default 5 in LiveRxView, StationView, DecodeTestView. Settings caption "Starts at +5 dB. Test on a dummy load: if the ALC is pegged, dial it back; if the radio won't key, nudge it up." Radio tips: both TX level rows "+5 dB (the default)" + tip "Start at +5 dB (the default)". User guide + docs/User-Guide.md updated. Note: defaults only apply to fresh installs; existing devices keep their stored slider value.
Backups: Waterfall-20261207b, LiveRx-20261207, LiveRxView-20261207b, StationView-20261207c, DecodeTestView-20261207, RadioTipsView-20261207b, UserGuideView-20261207d, backup/User-Guide-20261207c.md.
Cmd+B clean; fix 1 VERIFIED on iPad 2026-12-07 (Sal: "yes", waterfall keeps moving after Settings → COMMS); fix 2 VERIFIED (Sal: "old history stays" after a PTT over). Next: commit + push; PTT over then release (waterfall keeps history); then commit + push. Still to check on iPad: picker popover position, landscape layout.
Phase: 2 (Transmit) DONE on the bench. Receive proven end to end on a real station (K0PFX). Session 6 polish under way.
Prompts since last update: 0 (rewrite 70, 2026-12-09: TX tile verified; commit next; then raw PNGs + Gemini prompts)
**Last pushed commit: 8995f05** (2026-12-07). Only uncommitted change: this handoff rewrite + backup.

**LATEST (2026-12-07):**
- Polish batch 2 COMMITTED + PUSHED: c166d07.
- Dark mode check of Radio setup tips + User guide topic page: reads clearly, no fixes needed.
- NEW (Sal's request, OK'd): explain that headphones are for listening only and the app transmits from the iPhone's own mic (bottom edge). CODED, not built: Settings > Headphones footer; Setup step 3 item 4; Radio setup tips > Before you transmit NEW tip "Talk into the iPhone, not your headphones" (and "Listen first" renamed "Check the frequency first" per Sal's writing rule); User guide: What you need bullet, COMMS Muted section para, Transmitting step 4; docs/User-Guide.md matched (3 spots). Backups: StationView-20261207b, SetupView-20261207, UserGuideView-20261207b, RadioTipsView-20261207, backup/User-Guide-20261207.md.
- ALSO CODED 2026-12-07 (Sal: new step of its own + PTT alert line): Setup now 7 steps. NEW step 5 "How you talk on the air" (talkStep: headphones "Hear" in blue + iPhone with mic "Talk" in orange; text "Your headphones only play what you hear. Your voice always goes in through the iPhone's own microphone, at the bottom edge."; two REQUIRED boxes: "My headphones are for listening only" / "I'll hold the iPhone close to my mouth" ("...Don't leave the iPhone on the table; the other station may not hear you clearly."); hint "Check both to continue."). Reporter is now step 6, Ready step 7; lastStep 6 → 7; all "Step N of 6" → "of 7". PTT first-press alert adds "Hold the iPhone close to your mouth; headphones are for listening only." User guide Quick start step 1 + docs/User-Guide.md (setup list + alert note) updated. Backups: SetupView-20261207b, LiveRxView-20261207, UserGuideView-20261207c, backup/User-Guide-20261207b.md.
- 2026-12-07: built + VERIFIED on iPhone (Sal: "Looks great!"): new setup step 5 and the listening-only wording. **COMMITTED + PUSHED 8995f05.** Light mode spot check of the Settings cards: VERIFIED 2026-12-07 (Sal: "yes"). Next: iPad check (layout, picker popover position, Setup tile picker).

**NOW (2026-12-07): polish batch 2 CODED, not built yet** (Sal: "Go ahead and make the four changes" + his MAP icon request). Wrap-up commit 7fd1dbd was pushed 2026-12-03, so item #0 below is DONE.
- Dark mode #1 Waterfall.swift: idle (no image) = Color(.secondarySystemBackground) panel + "Tap Start receiving to see the band"; black only once there's a picture; 1 pt rounded border (secondary 35%).
- Dark mode #2 NEW free func cardTint(_ UIColor, light: 0.12, dark: 0.28) in StationView.swift (dynamic UIColor); Radio setup tips card (systemOrange), User guide card (systemBlue, light 0.10), User guide Start here card (systemGreen).
- Dark mode #3 Settings > Callsign lookup: LabeledContent "HamQTH username" / "HamQTH password" (placeholders "optional" / "saved"), trailing fields.
- MAP (Sal's request): NEW StationDot in MapEffects.swift: listening = 12 pt orange dot (white 1 pt edge, light shadow); transmitting = 22 pt red dot + red ripple (spring grow); same hit effects (pop, cyan sonar ring, SNR flash); 32 pt tap target. MapView: other stations use StationDot (old StationPin call commented); your blue "me" StationPin MOVED to the end of the Map builder so it's drawn last (HYPOTHESIS: MapKit honors builder order; small dots make it moot in practice); cyan shot lines lineWidth 3 → 4 + .mapOverlayLevel(level: .aboveLabels). Note: MapKit always draws annotations above overlays, so lines can't be drawn above the dots themselves; small dots are the fix.
- Backups: MapView-20261207, MapEffects-20261207, Waterfall-20261207, StationView-20261207, UserGuideView-20261207.
- 2026-12-07: built and checked on iPhone (Sal: "Looks great"). Next: commit + push. Still to see in dark: Radio setup tips page, a User guide topic page; light mode spot check of the cards.

## Update Rule (read first)
- Claude reads this file FIRST at the start of every chat.
- Claude counts Sal's prompts. After every 4th prompt, Claude rewrites this whole file (never a partial diff), resets the counter to 0, and says "handoff.md updated" in one line. Also on "wrap up" / session end.
- Bump the Date each rewrite; bump Session only when a new chat starts.
- If something looks stale or contradictory, flag it under Open Questions; don't guess.
- This file wins over other notes unless Sal says otherwise.
- Dated backups (cp -n, check the name is free) before editing important files. Swift backups: SkipZoneComms/backup/. C helper backups: Spikes/backup/. Handoff/doc backups: backup/.
- After every commit: `git push` (commit alone stays on the Mac).

## Where We Stopped (pick up here) [2026-12-03]
0. **Last pushed commit: d1da2a3** (polish batch 1). Only uncommitted change: this handoff rewrite + its backup. First step next chat: `cd ~/Documents/Personal/Sal/programming/SkipZoneComms && git add -A && git commit -m "Handoff rewrite 59: wrap-up" && git push`.
1. Then continue **Session 6 step 3 (visual + flow pass)**, starting with a **dark mode check**: Sal switches the iPhone to dark mode and sends screenshots of COMMS (idle + receiving), MAP, LOG, SETTINGS, Radio setup tips, User guide. Claude proposes the 3 to 5 highest-impact fixes before any code.
2. Remaining step 3 items after dark mode: iPad layout + picker popover position; Setup screen tile opens the picker; waterfall look; MAP pin cluster in the eastern US; full flow walk-through (first launch → setup → first decode → first transmit; empty states; error messages say what to do next).
3. Then step 4 (ship prep), then the first on-air two-way contact.

## Milestone (2026-12-03)
**K0PFX decoded over the air** on 60 m (5.3685 MHz USB, QMX mini, iPhone 16 Pro Max): Melvyn L Whitten, EM48sr, 1,709 mi, +12 dB. Callsign from the EOO, US flag, name/city lookup and distance all filled in automatically. Receive works end to end on a real station. Two-way contact still to do.

## What got done 2026-11-30 to 2026-12-03 (commits, all pushed)
| Commit | What |
|---|---|
| c75e1d1 | Settings tab (was Station); Radio setup tips at top; radio tips v3 |
| 5f3cef6 | QMX VOX threshold/hold + CAT timeout (disabled) in tips |
| 34003e1 | DR-891 tips, Tap to talk, Listening On tile = button, Settings > Headphones, Reporter version/message, Frequencies sheet (Use button, no wrap, sorted, 14.236 highlighted), Acknowledgements screen, user guide draft |
| 0c635e8 | Session 5 wrap-up (handoff 50, guide decisions) |
| 7ea065b | Text-fix pass: 21 wording fixes in 3 groups (TX level 0 dB caption, tap-mode wording, Setup/COMMS/Frequencies/Callsign/privacy/MAP wording, Diagnostics user-facing text) |
| ca16dd1 | Handoff 55; first push to GitHub working |
| b69be50 | User guide screen (UserGuideView.swift) + Settings card |
| d1da2a3 | Polish batch 1 (below) |

### Details worth keeping
- **QMX:** VOX On, Threshold 0 (keys on any audio; "Quiet the iPhone" covers stray sounds), Hold Time 10 (1.0 s), CAT timeout Disabled (was 120 s; would clip the EOO at the app's 2-minute limit).
- **FT-891 keying solved:** interface is a **Digirig DR-891** (not a Digirig Mobile); its built-in right-channel VOX fallback keys the radio. FT-891 VOX is OFF, 16-16 VOX SELECT = MIC.
- **FARGAN re-warm: CLOSED.** We warm once per receive session, same as FreeDV's reference pipeline (freedv-backend RADEReceiveStep.cpp).
- **Presence EQ A/B:** EQ OFF RMS -23.3 dBFS, peak -3.1; EQ ON RMS -23.2, peak -0.8 (brighter, less headroom). Both clean. Default stays OFF, labeled experimental.
- **GitHub:** remote git@github.com:salmancuso/SkipZoneComms.git; `main` tracks `origin/main`. First push failed once ("Connection closed by remote host", iCloud + 476 loose objects), second try worked.
- **User guide (in app):** Settings > blue "User guide" card below Radio setup tips. Searchable list, green "Start here" card (Quick start), 14 topics in 4 groups (Getting started, Using the app, Good to know, Help), a "Next" button on every topic. VOX + tested-radios warning; "Why RADE gets through" power math with 3 FreeDV links. Source text: docs/User-Guide.md (keep both in sync).
- **Polish batch 1 (d1da2a3, verified on iPhone):**
  1. COMMS title smaller (.title2.bold); NEW **status pill** under Start/Stop: green SYNC + SNR / orange Searching... / gray Idle, "In -49.6 dBFS" on the right while running, tuning warning inside. Old statusStrip call commented out (view kept, unused).
  2. PTT subtitle one line, normal font: "W6SAL is sent when you stop" (ending: "Sending W6SAL, then back to listening"); button a little shorter.
  3. Radio setup tips values: regular semibold orange (was monospaced), extra spaces collapsed.
  4. Settings > Station: labeled "Callsign" / "Grid square"; TX level readout on one line.
  5. "LISTENING ON" header clear of the picker icon; Log rows show time only (new formatTimeOnly in DisplayFormat.swift); User guide shows Quick start once (Start here card; still in search results and first for Next).

## Session 6 plan
Sal's definition of polish (2026-11-29): "it looks slick, has intuitive flow and people feel empowered to use it."
- Step 1: text-fix pass. **DONE** (7ea065b).
- Step 2: User guide screen. **DONE** (b69be50).
- Step 3: visual + flow pass. **Batch 1 DONE** (d1da2a3). Next: dark mode, iPad, Setup tile picker, waterfall, MAP cluster, flow walk-through (see Where We Stopped).
- Step 4: ship prep: original app icon (no FreeDV logo); privacy policy on salmancuso.com; App Store screenshots + description; App Review prep (mic, local network, location usage strings); domain/trademark checks; App Store Connect name reservation; Xcode warnings cleanup (ask first); TestFlight beta (club friends).
- After that: first on-air two-way RADE contact. Recheck tail cut-off and Reporter RX callsign after a real decode. Then email Peter Marks VK3TPM for the alternative software listing: https://freedv.org/alternative-freedv-rade-v1-software/

## Phase 2 status (TX) [bench-proven]
- Plan: docs/Phase2-TX-Plan.md.
- TX-0 (ae2dd4e) encoder + EOO callsign; TX-1 (b0e92be) file/tone to radio; TX-2a (ec5908f) streaming; TX-2b (c7db244) live PTT, quiet-iPhone alert, 2-min timeout, stop on leaving COMMS; mic chain (502ec68); Reporter TX (21ba32d); picker (763113d); TX-3 polish DONE (tips, tap to talk).
- TX-4 first on-air two-way contact: NOT done.
- TX chain: iPhone mic → 16 kHz → 100 Hz low-cut → AGC (-20 dBFS) → -3 dBFS limiter → szc_tx (RADE V1) → TX level (txLevelDb, default 0) → soft limit → hardware-rate stereo → USB → radio VOX / DR-891 keys it → release (or second tap): EOO with callsign + 1 s tail → restore RX session.

## RADIO SETTINGS (bench, as of 2026-12-03; mirrored in Radio setup tips)
### QRP Labs QMX mini (USB-C to iPhone)
- USB above 10 MHz, LSB below 10 MHz (channels near 5.3 MHz use USB). Never Digi for RADE.
- **Menu > SSB > Input = USB (NOT Auto).**
- **VOX On, VOX Threshold 0, VOX Hold Time 10 (1.0 s). CAT timeout Disabled.**
- TX AGC/EQ defaults. Receive AGC must stay ON (defaults: Threshold S 8, Slope 80, Noise filter 10, Hang 80, Smooth 50, Recovery 10 dB/s, Sample blocks 2, Display On, 3 dB/bar).
- USB audio 48 kHz 2 ch. If USB audio goes silent: power-cycle, replug USB.
- Refs: https://qrp-labs.com/qmxp/ssbbeta.html ; https://qrp-labs.com/images/qmx/manuals/operation_1_04_003.pdf ; https://qrp-labs.com/images/qmx/manuals/cat_1_04_001.pdf

### Yaesu FT-891 + Digirig DR-891
- Plain USB (not DATA). 11-05 SSB MIC SELECT = REAR. 16-01 HF SSB PWR = 5 W on the bench (revert after).
- Keying: DR-891 keys on right-channel audio. FT-891 VOX OFF; 16-16 VOX SELECT = MIC.
- ATT ON when it's the receiver on the bench. Processor / NR off. Dummy load for all TX tests.
- Ref: https://digirig.net/digirig-dr-891-setup-manual/

### FreeDV 2.4.1 on the Mac (reference receiver only; out of scope for the app)
- RADEV1, Hamlib FT-891 38400, CAT PTT, "Use USB/LSB instead of DIGU/DIGL", "No frequency or mode changes", Speaker Level 0 dB, Reporting OFF on the bench. Record "From Decoder" to judge voice.

### iPhone (SkipZone Comms)
- TX audio level: start at 0 dB, then adjust (Sal tests at various levels; was at +5 dB for testing). Mic AGC + limiter ON. Presence EQ OFF. Quiet the iPhone before transmitting.

## Decisions Made (with date)
- 2026-11-14: Name SkipZone Comms ("SkipZone Comms: FreeDV RADE", "Digital voice for HF radio", "Talk through the skip zone."). RADE only. Original icon, no FreeDV logo. Free, no ads.
- 2026-11-15: QMX primary, FT-891 + Digirig second. rade_c (BSD); own build script; vendor/ never modified.
- 2026-11-24: szc_ C prefix; bridging header only szc_*.h; iPhone + iPad, iOS 18.0; bundle com.salvatorepuccimancuso.SkipZoneComms.
- 2026-11-24: Speech muted whenever output is radio-like; radio input never wired to output.
- 2026-11-24: No classes (structs + free functions, serial queues, Mutex/Atomic globals).
- 2026-11-25: Title "SkipZone Comms". Tabs COMMS / MAP / LOG / SETTINGS.
- 2026-11-25: INCLUSIVE AUDIENCE: never write "Scout(s)", "JOTA" or "Jamboree" in the app, docs, store listing, mockups or this file.
- 2026-11-25: Calling frequencies are suggestions; users can type any frequency.
- 2026-11-25: Contact log JSON + Codable; exports UTC; ADIF MODE DIGITALVOICE / SUBMODE FREEDV.
- 2026-11-25: cty.dat bundled with permission from Jim Reisert AD1C (per Sal).
- 2026-11-25: Online lookup = callook.info then HamQTH (password in Keychain).
- 2026-11-27: TX timeout 2 min; built-in iPhone mic. Keying by radio VOX (no USB serial CAT on iPhone without MFi/DriverKit). Check the radio's TX audio source first on every new radio.
- 2026-11-29: Don't rely on desktop FreeDV settings; fix things on the app's TX side. Presence EQ off by default.
- 2026-11-29: Radio wording: frequency OR band, never mixed; sideband rule stated by frequency.
- 2026-11-29: "Radio setup tips" at top of Settings, visually prominent.
- 2026-12-02: Mac-side settings are out of scope (iPhone only).
- 2026-12-03: "User guide" card right below Radio setup tips; includes the VOX + tested-radios note (QMX mini, FT-891 + DR-891) and the RADE vs SSB power math (lab results, not a promise).
- 2026-12-03: TX level: start at 0 dB, then each operator finds what works for their radio (watch ALC). The app never prescribes a final number.
- 2026-12-07: TX level DEFAULT changed to +5 dB (Sal, after iPad testing). Still a starting point; users dial back if too hot.
- 2026-12-03: Wired/USB outputs stay muted for decoded speech (safety); documented (Bluetooth or iPhone speaker).
- 2026-12-03: PTT wording follows hold/tap mode. Tap to talk default OFF.
- 2026-12-03: Credits consistent (no "used with permission" on any single credit). Reporter version string "SkipZone Comms" (no number). Independence statement per Peter Marks VK3TPM.
- 2026-12-03: HF calling list sorted strictly low to high; 14.236 highlighted.
- 2026-12-03: Live status (SYNC/SNR/input) lives in a pill under Start/Stop, above the fold.
- 2026-12-09: iPad uses the FULL screen width (no centered column; Sal rejected the 720 pt cap).
- 2026-12-07: MAP: other stations are small orange dots; transmitting = bigger red dot with ripple; your blue pin drawn last (on top).
- 2026-12-07: Headphones are for listening only; the app always transmits from the iPhone's own mic. Setup has a required step for it ("How you talk on the air"), and the PTT first-press alert repeats it.

## App Code Map (SkipZoneComms/SkipZoneComms/, synced folder: new files auto-compile)
- ContentView.swift (tabs, Reporter resume, background loop, setup cover); MyApp.swift.
- LiveRx.swift (receiver, audioSessionQueue, prepareSessionForPickerBlocking); LiveRxBackground.swift (0.25 s tick: speech mute, Reporter RX reports); LiveRxView.swift (COMMS: title, tiles, Start/Stop, statusPill, waterfall, PTT orchestration incl. tap mode, mic readout, Last heard, Details, Audio, message line; RoutePickerButton).
- LiveTx.swift (live TX + mic chain). TxPlayback.swift (TX route, file/tone playback, kTxLevelDb).
- TxTest.swift, StreamTest.swift, DecodeTest.swift (speechOutputCheck), DecodeTestView.swift (Diagnostics).
- CommsCards.swift: QuickFrequency lists, FrequencyTile/FrequencySheet, openRoutePicker() + HeadphonesTile, PTTState/kPttTapToggle/PTTButton, LastHeardCard.
- StationView.swift (= Settings: Radio setup tips card, User guide card, Station, Radio frequency, Headphones, Transmit, Display, FreeDV Reporter, Callsign lookup, More + footer).
- RadioTipsView.swift, UserGuideView.swift, AcknowledgementsView.swift, SetupView.swift.
- Waterfall.swift, AudioPresets.swift, DisplayFormat.swift (formatClock, formatTimeOnly, formatDistance), Reporter.swift, StationMap.swift, MapView.swift, MapEffects.swift, Maidenhead.swift, ContactLog.swift, LogView.swift, LogExport.swift, CallsignCountry.swift + cty.dat, CallsignLookup.swift, CallsignInfoView.swift, Keychain.swift.
- Bridging header: szc_rade_decode_file.h, szc_rade_rx_stream.h, szc_callsign.h, szc_rade_encode_file.h, szc_rade_tx_stream.h.
- C helpers: Spikes/ios-build/helpers/. Build `zsh Spikes/ios-build/build-ios.sh` after any helper change, then Cmd+R.
- docs/: Phase0-Audio-Matrix.md, License-Audit-rade_c.md, Phase1-Bench-Test-FT891-to-QMX.md, Phase2-TX-Plan.md, User-Guide.md (source for the in-app guide).
- Repo root (git-ignored): "FreeDV for iPhone and iPad.pdf" (Peter Marks VK3TPM's PLT email, 2026-11-14), USER_MANUAL.pdf.

## Settings keys (UserDefaults / @AppStorage)
stationCallsign, stationGrid, stationFrequencyMHz, stationMessage (default "SkipZone Comms (iPhone)"), reportingOn, gridDigits; timeShowUTC, unitsMetric; inputTrimDb, speechVolumeDb, eqBassDb, eqMidDb, eqTrebleDb; commsDetailsOpen, commsAudioOpen; setupComplete, licenseMode, quietAcknowledged; callsignLookupOn, hamqthUsername (password in Keychain "hamqth"); txLevelDb, micAgcOn, micPresenceOn, pttTapToggle; mapBand, mapSameFrequency; callsignGridCache.

## Licensing and Credits (Acknowledgements screen built)
- rade_c (BSD-2, Peter B Marks); RADE modem/API (BSD-style, David Rowe); neural enc/dec (BSD-style, Amazon / Jan Buethe); freedv-backend rade_text + LDPC (BSD-2, Mooneer Salem); Opus/LPCNet/FARGAN (BSD-3 + patent grants, Xiph.Org and contributors); KISS FFT (BSD-3, Mark Borgerding). Full texts in AcknowledgementsView.swift.
- Don't copy freedv-backend SocketIoClient.cpp (GPL/LGPL). Lee BX4ACP's RADE_decode (LGPL): nothing copied.
- cty.dat: Jim Reisert AD1C. HamQTH, callook.info (FCC data), FreeDV Reporter.

## FreeDV Reporter protocol (short)
wss://qso.freedv.org/socket.io/?EIO=4&transport=websocket; "40{auth}" role report, callsign, grid_square, version "SkipZone Comms", rx_only false, os, protocol_version 2; events freq_change, tx_report, message_update (each keystroke), rx_report (every 10 s in sync with blank callsign, plus one per decoded callsign). One row per callsign.

## Next Steps (first step only is required)
1. Sal: commit + push this handoff rewrite (see Where We Stopped #0).
2. Dark mode screenshots → Claude proposes fixes (ask before coding).

## Open Questions (who said what)
- **OPEN BUG (Sal, 2026-12-07, iPad):** on 7.0830 MHz (antenna disconnected) a signal came through and **the waterfall froze during the decode**; the rest of the app stayed responsive. Stop + Start receiving got it "listening" again. Not yet known: did the status pill (input level, SYNC) and Details "Speech: x s of y s" keep counting while the waterfall was frozen? (waterfall-only vs whole RX pipeline stall). Was the signal even RADE (7.083 is the 40 m data area; could be a false sync)? Commit of the waterfall/TX-default work is still pending until this is understood.
- Is the tail cut-off fully gone? (Likely the bench overload; recheck on air.)
- HamQTH setup in onboarding or only Settings? (asked 2026-11-25, unanswered)
- Xcode warnings (pre-existing): LiveRx/LiveTx "Capture of 'rx'/'tx' with non-Sendable type 'OpaquePointer' in a '@Sendable' closure"; Reporter "Result of call to 'withLock' is unused"; TxPlayback "Consider using asynchronous alternative function"; project "Update to recommended settings". Cleanup before ship (ask first).
- Reporter message sends on every keystroke; consider sending on submit/after a pause (not raised by Sal; ask).
- Diagnostics test-transmit buttons don't check callsign/setup like PTT (they do refuse if output isn't the radio). Sal deferred 2026-12-03.
- Walter Holmes K5WH's PLT role is inferred from the PLT email list (Sal OK'd the wording).
- Lee BX4ACP collaboration; Peter's iPhone dead ends; domain/trademark; repo out of iCloud (still recommended).

## Environment
- Mac: Apple Silicon MacBook Pro, Xcode 27.2, iPhoneOS 27.2 SDK, FreeDV 2.4.1. iPhone 16 Pro Max "W6SAL" (iOS 27.0.1); iPad Pro 12.9-inch (M2) "Sal's iPad" (Developer Mode on since 2026-12-07).
- Radios: QMX mini, FT-891 + Digirig DR-891, dummy load. Headphones: AirPods Pro, Bose NC 700.
- Repo: ~/Documents/Personal/Sal/programming/SkipZoneComms (main, iCloud-synced), GitHub github.com:salmancuso/SkipZoneComms. Last pushed commit: d1da2a3 (2026-12-03).

## Gotchas Learned
- Bench overload: two radios inches apart can overload the receiver front end → smeared waterfall, missing EOO callsign, clipped tail. Fix: receiver ATT on, input gain down.
- RADE + EQ: the neural vocoder rebuilds the voice; EQ changes who you sound like. Feed it clean, leveled, natural speech.
- QMX SSB from USB audio: Menu > SSB > Input = USB, not Auto. Check the TX audio source first on any new radio.
- Know the exact interface model: a Digirig DR-891 keys on right-channel audio by itself; a Digirig Mobile does not.
- Cmd+B only builds; Cmd+R installs and relaunches on the iPhone.
- New device (or new iPadOS/iOS version): Xcode's "Copying OS library symbols" runs once and can take a long time. Keep the device on a direct USB-C data cable, unlocked and awake; don't cancel. Developer Mode switch (Settings > Privacy & Security) only appears after the device is connected to Xcode once.
- New Terminal windows open in ~: always `cd` into the repo before git commands.
- `git commit` is local; `git push` sends it to GitHub. If a push dies with "Connection closed by remote host", run it again; `git gc` packs objects if it keeps happening.
- Stale .git/index.lock: if old, 0 bytes and no git running, `rm .git/index.lock` and retry. Claude uses read-only `git --no-optional-locks status/log` only; Sal runs all writes.
- Some vendor/ and Spikes/ files are iCloud placeholders in Claude's shell ("Resource deadlock avoided"); read them with the Read tool.
- A locked screen suspends the app; keep the screen awake while transmitting/testing.
- RADE receivers need ~1 s of audio after the EOO.
- After a .multiRoute TX session, deactivate the session before restoring .playAndRecord or Bluetooth won't come back.
- AVRoutePickerView: invisible overlays are unreliable. Working pattern: a hidden picker in the window pressed from code (openRoutePicker), plus a visible icon fallback.
- SwiftUI `Section("Title")` has no footer; use `Section { } header: { } footer: { }`.
- The COMMS message line is the very last line (below Audio) and only shows the start text until something replaces it.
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
