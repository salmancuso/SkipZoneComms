# SkipZone Comms handoff.md
Session: 5 chat, continued (now Session 6 step 4: SHIP PREP).
Date: 2026-12-09 (rewrite 72; previous version saved as backup/handoff-20261209-before-rewrite72.md)
Phase: 2 (Transmit) DONE on the bench. Receive proven end to end on a real station (K0PFX). Session 6 polish DONE; ship prep under way.
Prompts since last update: 0 (rewrite 72, 2026-12-09: added working directory paths + image design chat brief; Sal is opening a separate chat for artwork)

## Working Directory (absolute paths on Sal's Mac)
- **Project root (Cowork folder, git repo):** `/Users/smancuso/Documents/Personal/Sal/programming/SkipZoneComms`
- Xcode project: `/Users/smancuso/Documents/Personal/Sal/programming/SkipZoneComms/SkipZoneComms/SkipZoneComms.xcodeproj`
- App sources (synced folder, new files auto-compile): `/Users/smancuso/Documents/Personal/Sal/programming/SkipZoneComms/SkipZoneComms/SkipZoneComms/`
- Asset catalog: `/Users/smancuso/Documents/Personal/Sal/programming/SkipZoneComms/SkipZoneComms/SkipZoneComms/Assets.xcassets` (has AccentColor.colorset only; **no AppIcon.appiconset yet**, 2026-12-09)
- Swift backups: `.../SkipZoneComms/SkipZoneComms/backup/`. Handoff/doc backups: `.../SkipZoneComms/backup/`. C helper backups: `.../SkipZoneComms/Spikes/backup/`.
- Docs: `.../SkipZoneComms/docs/` (User-Guide.md is the source for the in-app guide).
- Marketing artwork (to create): `/Users/smancuso/Documents/Personal/Sal/programming/SkipZoneComms/marketing/` with `icon/gemini/` (raw Gemini outputs), `icon/final/` (1024 × 1024 Any / Dark / Tinted), `screenshots/raw/iphone`, `screenshots/raw/ipad`, `screenshots/backgrounds/`, `screenshots/final/`.
- `~` paths in this file mean `/Users/smancuso`.

## Image Design Chat Brief (Sal is starting a separate chat for artwork, 2026-12-09)
- Scope: app icon (Any, Dark, Tinted) + App Store screenshot backgrounds + composited final screenshots. No Swift changes in that chat unless Sal OKs them (adding the AppIcon set to Assets.xcassets counts as a project change: ask first).
- Round 1 icon (flat vector: orange rainbow arcs, tower left, mic right, cyan sky arc) REJECTED: "Meh, I want something more exciting and enticing with realistic characteristics."
- Round 2 prompt (given 2026-12-09): photoreal 3D render, cinematic lighting, one bold centered subject (~70% of frame, readable at 60 px), 4 concepts: (1) chrome broadcast mic lit orange from below with glowing waves; (2) Earth's curve at night from orbit, one orange beam bouncing off a cyan ionosphere layer; (3) glass sphere with an orange voice waveform inside, cyan refraction; (4) machined aluminum tuning knob with an orange indicator and a cyan arc reflection. Palette navy #0B1E3A to black, orange #FF8A1F, cyan #2EC4E6. Square, full bleed, no rounded corners, no text/letters/numbers/logos, 1024 × 1024. Results not seen yet.
- Rules for artwork: no FreeDV logo; "FreeDV RADE" only as a description; never "Scout(s)", "JOTA" or "Jamboree"; no em dashes in any copy; Gemini makes art only, Claude adds all text and real screenshots.
- Specs, headlines and the screenshot plan are in "Where We Stopped" below.
**Last pushed commit: 04789df** (2026-12-09, status pill "Transmitting" + Start greyed out during an over). main is in sync with origin/main. Only uncommitted change: this handoff rewrite + its backup.

## Update Rule (read first)
- Claude reads this file FIRST at the start of every chat.
- Claude counts Sal's prompts. After every 4th prompt, Claude rewrites this whole file (never a partial diff), resets the counter to 0, and says "handoff.md updated" in one line. Also on "wrap up" / session end.
- Bump the Date each rewrite; bump Session only when a new chat starts.
- If something looks stale or contradictory, flag it under Open Questions; don't guess.
- This file wins over other notes unless Sal says otherwise.
- Dated backups (cp -n, check the name is free) before editing important files. Swift backups: SkipZoneComms/backup/. C helper backups: Spikes/backup/. Handoff/doc backups: backup/.
- After every commit: `git push` (commit alone stays on the Mac).

## Where We Stopped (pick up here) [2026-12-09]
**Ship prep, artwork.** Sal: "lets get this in the app store. I need to make an icon(s) and I need prompts to ask Gemini for the other artwork."
1. **App icon, round 1 REJECTED** (Sal, 2026-12-09: "Meh, I want something more exciting and enticing with realistic characteristics."). Round 1 was flat vector: orange rainbow arcs over navy, tower on the left, mic on the right, cyan sky arc (4 variations, all too flat/clip-art).
2. **Round 2 prompt given** (2026-12-09): photoreal / 3D rendered direction, one bold hero object, still readable at 60 px. Sal runs it in Gemini and sends the results.
3. After Sal picks one: dark + tinted versions (iOS 18+), then Claude cleans each to 1024 × 1024 PNG (square corners, no alpha, no text) and adds them to the Xcode asset catalog AppIcon (Any / Dark / Tinted). Ask before touching the project.
4. **Screenshot backgrounds:** Gemini Prompt 3 (night-side Earth from orbit, orange + cyan signal arcs, empty center/upper third, no text/devices/UI). iPhone portrait 9:19.5; iPad 3:4 portrait or 4:3 landscape (Sal's iPad shots are landscape). Claude composites the real screenshots + headlines at exact sizes.
5. **Raw screenshots:** Sal saves full-res Xcode "Take Screenshot" PNGs into SkipZoneComms/marketing/screenshots/raw/iphone and /raw/ipad (folders not created yet; chat attachments are downscaled).

### App Store artwork specs
- Icon: 1024 × 1024 PNG, square corners (iOS rounds them), no transparency, no text. iOS 18+ also takes Dark and Tinted variants. No FreeDV logo (PLT request).
- iPhone screenshots: 6.9" set 1320 × 2868 (iPhone 16 Pro Max native) AND 6.3" set 1206 × 2622 (Claude resizes; Apple's page and guides disagree on which is required, so upload both).
- iPad: 13" set 2048 × 2732 portrait or 2732 × 2048 landscape (iPad Pro 12.9" M2 native). PNG/JPEG, no alpha, 1 to 10 per size.
- First 3 screenshots appear in search results.
- Plan: Gemini makes only background/hero artwork; Claude composites real screenshots + headline text (AI tools garble text and invent fake UI; Apple wants the real app).

### Draft headlines (Sal may edit)
1. Digital voice that gets through. Free, no ads.
2. See who's on the air, worldwide.
3. Hold to talk. Your callsign goes out automatically.
4. Set up in about 3 minutes.
5. A guide for every screen.
6. Log contacts. Export ADIF.

### Screenshot review (2026-12-09, dark mode chosen)
- KEEPERS: both MAPs, both User guides, Settings top.
- Hero candidate: iPad COMMS in SYNC (SNR 11.1 dB, -0.4 Hz; no callsign yet, mid-over). Also iPad TRANSMITTING shot (re-take after the TX tile/pill change, which is now in).
- Still wanted: setup step 5 "How you talk on the air"; LOG redo (current entry is test data "SOMECALLSIGN / Some Dude / VG67tv": delete it; log 2 or 3 real decodes). Optional: iPad Listening On picker open.
- Callsign-not-decoded on one over: CLOSED (Sal has seen it decode in his own testing).

### Rest of ship prep (after artwork)
Privacy policy on salmancuso.com; App Store description/listing; App Review prep (mic, local network, location usage strings); domain/trademark checks; App Store Connect name reservation ("SkipZone Comms: FreeDV RADE", subtitle "Digital voice for HF radio"); Xcode warnings cleanup (ask first); TestFlight beta (club friends). Then the first on-air two-way RADE contact, then email Peter Marks VK3TPM for the listing: https://freedv.org/alternative-freedv-rade-v1-software/

## Milestone (2026-12-03)
**K0PFX decoded over the air** on 60 m (5.3685 MHz USB, QMX mini, iPhone 16 Pro Max): Melvyn L Whitten, EM48sr, 1,709 mi, +12 dB. Callsign from the EOO, US flag, name/city lookup and distance all filled in automatically. Two-way contact still to do.

## Commits (all pushed)
| Commit | What |
|---|---|
| c75e1d1 | Settings tab (was Station); Radio setup tips at top; radio tips v3 |
| 5f3cef6 | QMX VOX threshold/hold + CAT timeout (disabled) in tips |
| 34003e1 | DR-891 tips, Tap to talk, Listening On tile = button, Settings > Headphones, Reporter version/message, Frequencies sheet, Acknowledgements, guide draft |
| 0c635e8 | Session 5 wrap-up |
| 7ea065b | Text-fix pass (21 wording fixes) |
| ca16dd1 | Handoff 55; first push to GitHub working |
| b69be50 | User guide screen (UserGuideView.swift) + Settings card |
| d1da2a3 | Polish batch 1 (status pill, PTT subtitle, tips values, Station labels, time-only log rows) |
| 7fd1dbd | Wrap-up 2026-12-03 |
| c166d07 | Polish batch 2: dark mode (waterfall idle panel, cardTint, HamQTH labels) + MAP StationDot / me pin last / lines above labels |
| 8995f05 | Headphones = listening only; Setup step 5 "How you talk on the air"; PTT alert mic line |
| a5f4a51 | iPad fixes (waterfall TimelineView, keep waterfall after PTT, +5 dB TX default) + radio takeover banner (throb) |
| (pushed) | iPad full width (720 pt cap reverted) + 220 pt waterfall on iPad |
| 1177fde | Waterfall: hide the 1.5 kHz marker while idle |
| d823833 | Listening On tile: "TRANSMITTING TO / On the air" in red during an over |
| 04789df | Status pill "Transmitting / Receive resumes when you stop"; Start/Stop disabled during an over |

### Details worth keeping
- **QMX:** VOX On, Threshold 0, Hold Time 10 (1.0 s), CAT timeout Disabled (was 120 s; would clip the EOO at the app's 2-minute limit).
- **FT-891 keying:** interface is a **Digirig DR-891**; its right-channel VOX fallback keys the radio. FT-891 VOX OFF, 16-16 VOX SELECT = MIC.
- **FARGAN re-warm: CLOSED.** Warm once per receive session, same as freedv-backend RADEReceiveStep.cpp.
- **Presence EQ A/B:** OFF RMS -23.3 dBFS, peak -3.1; ON RMS -23.2, peak -0.8. Default OFF, labeled experimental ("everybody should discover what works for them").
- **GitHub:** git@github.com:salmancuso/SkipZoneComms.git; main tracks origin/main.
- **User guide:** Settings > blue "User guide" card below Radio setup tips. Searchable, green "Start here" (Quick start), 14 topics in 4 groups, "Next" on every topic. Source text docs/User-Guide.md (keep in sync).
- **Radio takeover:** power-cycling the radio moves output to the radio's USB port (iOS behavior; no public API to pick an A2DP output). Auto session reset hypothesis = NO effect (bench 2026-12-07). Fix = solid orange throbbing RadioTakeoverBanner → openRoutePicker(). VERIFIED on iPad. "QMX Transceiver" is the port name the radio reports (portName), not hard-coded.
- **During an over** iOS shows the radio as the output; the tile now reads TRANSMITTING TO / <radio> / On the air (red), and returns to the headphones after release. Expected, not a bug.
- One universal app: every change applies to iPhone and iPad.

## RADIO SETTINGS (bench; mirrored in Radio setup tips)
### QRP Labs QMX mini (USB-C to iPhone)
- USB above 10 MHz, LSB below 10 MHz (channels near 5.3 MHz use USB). Never Digi for RADE.
- **Menu > SSB > Input = USB (NOT Auto).** VOX On, Threshold 0, Hold 10. CAT timeout Disabled.
- TX AGC/EQ defaults. Receive AGC ON (Threshold S 8, Slope 80, Noise filter 10, Hang 80, Smooth 50, Recovery 10 dB/s, Sample blocks 2, Display On, 3 dB/bar).
- USB audio 48 kHz 2 ch. If USB audio goes silent: power-cycle, replug USB.
- Refs: https://qrp-labs.com/qmxp/ssbbeta.html ; https://qrp-labs.com/images/qmx/manuals/operation_1_04_003.pdf ; https://qrp-labs.com/images/qmx/manuals/cat_1_04_001.pdf

### Yaesu FT-891 + Digirig DR-891
- Plain USB (not DATA). 11-05 SSB MIC SELECT = REAR. 16-01 HF SSB PWR = 5 W on the bench (revert after).
- Keying: DR-891 right-channel audio. FT-891 VOX OFF; 16-16 VOX SELECT = MIC.
- ATT ON when it's the receiver on the bench. Processor / NR off. Dummy load for all TX tests.
- Ref: https://digirig.net/digirig-dr-891-setup-manual/

### FreeDV 2.4.1 on the Mac (reference receiver only; out of scope)
- RADEV1, Hamlib FT-891 38400, CAT PTT, "Use USB/LSB instead of DIGU/DIGL", "No frequency or mode changes", Speaker Level 0 dB, Reporting OFF on the bench.

### iPhone / iPad (SkipZone Comms)
- TX audio level default +5 dB (fresh installs only; existing devices keep their slider value). Mic AGC + limiter ON. Presence EQ OFF. Quiet the iPhone before transmitting. Talk into the iPhone's own mic; headphones are for listening only.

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
- 2026-11-29: Fix things on the app's TX side, not desktop FreeDV settings. Presence EQ off by default.
- 2026-11-29: Radio wording: frequency OR band, never mixed; sideband rule stated by frequency.
- 2026-11-29: "Radio setup tips" at top of Settings, visually prominent.
- 2026-12-02: Mac-side settings are out of scope (iPhone/iPad only; no Mac build).
- 2026-12-03: "User guide" card right below Radio setup tips; VOX + tested-radios note; RADE vs SSB power math (lab results, not a promise).
- 2026-12-03: Wired/USB outputs stay muted for decoded speech (safety); documented.
- 2026-12-03: PTT wording follows hold/tap mode. Tap to talk default OFF.
- 2026-12-03: Credits consistent (no "used with permission" on any single credit). Reporter version string "SkipZone Comms" (no number). Independence statement per Peter Marks VK3TPM.
- 2026-12-03: HF calling list sorted strictly low to high; 14.236 highlighted.
- 2026-12-03: Live status (SYNC/SNR/input) lives in a pill under Start/Stop.
- 2026-12-07: TX level DEFAULT +5 dB (Sal, after iPad testing). A starting point; users dial back if too hot.
- 2026-12-07: MAP: other stations are small orange dots; transmitting = bigger red dot with ripple; your blue pin drawn last.
- 2026-12-07: Headphones are for listening only; the app always transmits from the iPhone's own mic. Required Setup step 5; PTT first-press alert repeats it.
- 2026-12-09: iPad uses the FULL screen width (Sal rejected the 720 pt cap). 220 pt waterfall on iPad (regular size class), 150 pt on iPhone.
- 2026-12-09: During an over, the tile reads TRANSMITTING TO / On the air (red), status pill reads Transmitting, Start/Stop disabled.
- 2026-12-09: Store screenshots in dark mode. Real app screenshots composited over Gemini backgrounds; Claude adds the headline text.
- 2026-12-09: Icon direction: NOT flat vector clip-art; Sal wants something "more exciting and enticing with realistic characteristics."

## App Code Map (SkipZoneComms/SkipZoneComms/, synced folder: new files auto-compile)
- ContentView.swift (tabs, Reporter resume, background loop, setup cover); MyApp.swift.
- LiveRx.swift (receiver, audioSessionQueue, prepareSessionForPickerBlocking, keepWaterfallOnNextStart); LiveRxBackground.swift (0.25 s tick: speech mute, Reporter RX reports); LiveRxView.swift (COMMS: title, tiles, takeover banner, Start/Stop, statusPill, waterfall, PTT orchestration incl. tap mode, mic readout, Last heard, Details, Audio, message line; RoutePickerButton).
- LiveTx.swift (live TX + mic chain). TxPlayback.swift (TX route, file/tone playback, kTxLevelDb).
- TxTest.swift, StreamTest.swift, DecodeTest.swift (speechOutputCheck), DecodeTestView.swift (Diagnostics).
- CommsCards.swift: QuickFrequency lists, FrequencyTile/FrequencySheet, openRoutePicker() + HeadphonesTile (transmitting param), RadioTakeoverBanner, PTTState/kPttTapToggle/PTTButton, LastHeardCard.
- StationView.swift (= Settings: cardTint helper, Radio setup tips card, User guide card, Station, Radio frequency, Headphones, Transmit, Display, FreeDV Reporter, Callsign lookup, More + footer).
- RadioTipsView.swift, UserGuideView.swift, AcknowledgementsView.swift, SetupView.swift (7 steps).
- Waterfall.swift (LiveWaterfallView TimelineView + cached image; idle panel), AudioPresets.swift, DisplayFormat.swift, Reporter.swift, StationMap.swift, MapView.swift, MapEffects.swift (StationDot), Maidenhead.swift, ContactLog.swift, LogView.swift, LogExport.swift, CallsignCountry.swift + cty.dat, CallsignLookup.swift, CallsignInfoView.swift, Keychain.swift.
- Bridging header: szc_rade_decode_file.h, szc_rade_rx_stream.h, szc_callsign.h, szc_rade_encode_file.h, szc_rade_tx_stream.h.
- C helpers: Spikes/ios-build/helpers/. Build `zsh Spikes/ios-build/build-ios.sh` after any helper change, then Cmd+R.
- docs/: Phase0-Audio-Matrix.md, License-Audit-rade_c.md, Phase1-Bench-Test-FT891-to-QMX.md, Phase2-TX-Plan.md, User-Guide.md.
- marketing/ (to create; full layout under Working Directory).
- Repo root (git-ignored): "FreeDV for iPhone and iPad.pdf" (Peter Marks VK3TPM's PLT email, 2026-11-14), USER_MANUAL.pdf.

## Settings keys (UserDefaults / @AppStorage)
stationCallsign, stationGrid, stationFrequencyMHz, stationMessage (default "SkipZone Comms (iPhone)"), reportingOn, gridDigits; timeShowUTC, unitsMetric; inputTrimDb, speechVolumeDb, eqBassDb, eqMidDb, eqTrebleDb; commsDetailsOpen, commsAudioOpen; setupComplete, licenseMode, quietAcknowledged; callsignLookupOn, hamqthUsername (password in Keychain "hamqth"); txLevelDb (default 5), micAgcOn, micPresenceOn, pttTapToggle; mapBand, mapSameFrequency; callsignGridCache.

## Licensing and Credits (Acknowledgements screen built)
- rade_c (BSD-2, Peter B Marks); RADE modem/API (BSD-style, David Rowe); neural enc/dec (BSD-style, Amazon / Jan Buethe); freedv-backend rade_text + LDPC (BSD-2, Mooneer Salem); Opus/LPCNet/FARGAN (BSD-3 + patent grants, Xiph.Org and contributors); KISS FFT (BSD-3, Mark Borgerding). Full texts in AcknowledgementsView.swift.
- Don't copy freedv-backend SocketIoClient.cpp (GPL/LGPL). Lee BX4ACP's RADE_decode (LGPL): nothing copied.
- cty.dat: Jim Reisert AD1C. HamQTH, callook.info (FCC data), FreeDV Reporter.
- Gemini-made artwork: Sal owns the prompts/outputs; check Google's terms allow commercial use in an App Store listing before submitting (not yet checked).

## FreeDV Reporter protocol (short)
wss://qso.freedv.org/socket.io/?EIO=4&transport=websocket; "40{auth}" role report, callsign, grid_square, version "SkipZone Comms", rx_only false, os, protocol_version 2; events freq_change, tx_report, message_update (each keystroke), rx_report (every 10 s in sync with blank callsign, plus one per decoded callsign). One row per callsign.

## Next Steps (first step only is required)
1. Sal runs the round 2 icon prompt in Gemini and sends the results.

## Open Questions (who said what)
- **OPEN BUG (Sal, 2026-12-07, iPad):** on 7.0830 MHz (antenna disconnected) a signal came through and the waterfall froze during the decode; the app stayed responsive; Stop + Start recovered it. Unknown: did input level and "Speech: x s of y s" keep counting (waterfall-only vs RX stall)? Was it even RADE (could be a false sync)? Not reproduced since the TimelineView change.
- Gemini image terms for commercial use (App Store icon/listing): verify before submission.
- Is the tail cut-off fully gone? (Likely the bench overload; recheck on air.)
- HamQTH setup in onboarding or only Settings? (asked 2026-11-25, unanswered)
- Xcode warnings (pre-existing): LiveRx/LiveTx "Capture of 'rx'/'tx' with non-Sendable type 'OpaquePointer' in a '@Sendable' closure"; Reporter "Result of call to 'withLock' is unused"; TxPlayback "Consider using asynchronous alternative function"; project "Update to recommended settings". Cleanup before ship (ask first).
- Reporter message sends on every keystroke; consider sending on submit/after a pause (not raised by Sal; ask).
- Diagnostics test-transmit buttons don't check callsign/setup like PTT. Sal deferred 2026-12-03.
- Walter Holmes K5WH's PLT role is inferred from the PLT email list (Sal OK'd the wording).
- Lee BX4ACP collaboration; Peter's iPhone dead ends; domain/trademark; repo out of iCloud (still recommended).

## Environment
- Mac: Apple Silicon MacBook Pro, Xcode 27.2, iPhoneOS 27.2 SDK, FreeDV 2.4.1. iPhone 16 Pro Max "W6SAL" (iOS 27.0.1); iPad Pro 12.9-inch (M2) "Sal's iPad" (Developer Mode on since 2026-12-07).
- Radios: QMX mini, FT-891 + Digirig DR-891, dummy load. Headphones: AirPods Pro, Bose NC 700.
- Repo: ~/Documents/Personal/Sal/programming/SkipZoneComms (main, iCloud-synced), GitHub github.com:salmancuso/SkipZoneComms. Last pushed commit: 04789df (2026-12-09).

## Gotchas Learned
- Bench overload: two radios inches apart can overload the receiver front end → smeared waterfall, missing EOO callsign, clipped tail. Fix: receiver ATT on, input gain down.
- RADE + EQ: the neural vocoder rebuilds the voice; EQ changes who you sound like. Feed it clean, leveled, natural speech.
- QMX SSB from USB audio: Menu > SSB > Input = USB, not Auto. Check the TX audio source first on any new radio.
- Know the exact interface model: a Digirig DR-891 keys on right-channel audio by itself; a Digirig Mobile does not.
- Cmd+B only builds; Cmd+R installs and relaunches on the device.
- New device (or new OS version): Xcode's "Copying OS library symbols" runs once and can take a long time. Keep the device on a direct USB-C data cable, unlocked and awake. Developer Mode switch only appears after the device connects to Xcode once.
- New Terminal windows open in ~: always `cd` into the repo before git commands.
- `git commit` is local; `git push` sends it to GitHub. If a push dies with "Connection closed by remote host", run it again; `git gc` packs objects if it keeps happening.
- Stale .git/index.lock: if old, 0 bytes and no git running, `rm .git/index.lock` and retry. Claude uses read-only `git --no-optional-locks status/log` only; Sal runs all writes.
- Some vendor/ and Spikes/ files are iCloud placeholders in Claude's shell ("Resource deadlock avoided"); read them with the Read tool.
- A locked screen suspends the app; keep the screen awake while transmitting/testing.
- RADE receivers need ~1 s of audio after the EOO.
- After a .multiRoute TX session, deactivate the session before restoring .playAndRecord or Bluetooth won't come back.
- AVRoutePickerView: invisible overlays are unreliable. Working pattern: a hidden picker in the window pressed from code (openRoutePicker), plus a visible icon fallback.
- iOS hands output to a newly connected USB audio device (radio power-cycle); no public API to force A2DP back. Banner + picker is the fix.
- SwiftUI `Section("Title")` has no footer; use `Section { } header: { } footer: { }`.
- SwiftUI `.task` polling loops can stop after a tab switch; TimelineView(.periodic) keeps redrawing.
- MapKit always draws annotations above overlays (lines can't go above dots); keep dots small.
- Member import visibility: every new Swift file imports each module it uses (e.g. Synchronization for Atomic).
- Swift exclusivity: don't read and write the same optional var in one statement.
- AVAudioConverter streaming: pointer flag + .noDataNow.
- Backups: cp -n and check the name is free.
- Chat image attachments are downscaled; store artwork needs the original full-res files.
- AI image tools garble text and invent UI: keep text and real screenshots out of the prompts; composite afterward.
- Web fetch is OFF in this workspace; WebSearch works. Sal runs builds and git.
- Large frequency offsets make RADE lock on shifted carriers: match radios exactly.
- FreeDV Start Modem with Hamlib can flip the FT-891 to DATA: use "No frequency or mode changes".

## Related Project: JS8 Mobile / SkipJS8
- ~/programming/js8-mobile (not mounted). QMX in Digi mode keys on audio automatically; SkipJS8 TX level ~90. Lessons: one serial audio queue; TX stereo at hardware rate; repos out of iCloud.
