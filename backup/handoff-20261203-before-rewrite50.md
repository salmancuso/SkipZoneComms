# SkipZone Comms handoff.md
Session: 5 (2026-11-30, "Small loose ends" chat)
Date: 2026-12-03 (rewrite 49; previous version saved as backup/handoff-20261203-before-rewrite49.md)
Phase: 2 (Transmit) is functionally DONE on the bench. PLAN (Sal, 2026-11-29): Session 5 = "Small loose ends" chat. Session 6 = front end polish + getting ready to ship.
Prompts since last update: 0 (rewrite 49, 2026-12-03: committed 34003e1; FARGAN item CLOSED; presence EQ A/B recordings checked)
**BATCHING (Sal, 2026-12-03): don't load anything on the iPhone yet; tick off more items, then one Cmd+R test of everything.** Pending on-device checks:
- Radio setup tips: FT-891 Connection + Keying rows (DR-891). **VERIFIED 2026-12-03.**
- Tap to talk: on and off (hold mode unchanged; tap starts/stops; 2-min timeout; leaving COMMS stops). **VERIFIED 2026-12-03** (Sal: "Yes, it works"; tap on/tap off on dummy load).
- FreeDV team acknowledgement (Sal OK'd 2026-12-03). CODED, not built: NEW FILE AcknowledgementsView.swift (independence statement per Peter's email; thanks David VK5DGR, Peter VK3TPM, Mooneer K6AQ, Walter K5WH + PLT; open-source list with full license text copied from vendor/rade_c LICENSE, rade_api.c, rade_enc.c, kiss_fft.c, freedv-backend LICENSE, Opus COPYING; data/services credits). StationView: "Acknowledgements" row (heart) in More; More section converted to header/footer form; footer "FreeDV RADE by David Rowe VK5DGR and the FreeDV team. Thank you." Backup StationView-20261203c. Source email: "FreeDV for iPhone and iPad.pdf" in repo root (PLT list incl. K5WH).
- DECISION (Sal, 2026-12-03): credits stay consistent; no "used with permission" on any one credit. Removed from cty.dat in AcknowledgementsView and the Settings > More caption (backup StationView-20261203d). Permission itself is still on record here (Decisions 2026-11-25).
- Acknowledgements + Settings footer: **VERIFIED on iPhone 2026-12-03** (Sal: "Looks good").
- Stale text spotted: SetupView welcome says "...and soon talk back." (transmit works now). Fix in polish pass (ask first).
- qso.freedv.org: Version column "SkipZone Comms"; Message edits from Settings > FreeDV Reporter show up.
- Listening On tile: tap anywhere opens the picker. **VERIFIED on iPhone 2026-12-03** (Sal: "This looks great"). Still to check: iPad popover position, Setup screen tile.
- Settings > Headphones: shows current output; Choose headphones opens the picker; doesn't disturb a running receiver.
- Frequencies sheet: "Type any frequency" header, blue "Use 14.236 MHz" button, keyboard-bar "Use", no wrapping of frequency at large text (note column wraps). **VERIFIED 2026-12-03**, plus HF list sorted low to high with 14.236 highlighted **VERIFIED 2026-12-03** (Sal: "Looks great").
- **COMMITTED 34003e1 (2026-12-03)**: "Session 5: DR-891 tips, tap to talk, headphones tile + Settings, Reporter version/message, Frequencies sheet, Acknowledgements, user guide draft".
- FARGAN re-warm (item d) INVESTIGATED 2026-12-03: our szc_rade_rx_stream.c warms FARGAN once per receive session (5-frame fargan_cont) and never again between overs. The FreeDV reference pipeline (vendor/freedv-backend/src/pipeline/RADEReceiveStep.cpp) does the same: reset() only clears the input FIFO and pending features; FARGAN is not re-initialized per over. So we match the reference. **CLOSED 2026-12-03** (Sal: "They seem fine"; no garbled first words heard).
- Presence EQ A/B on the bench (Sal, 2026-12-03, FreeDV "From Decoder" recordings): FDV_FromDecoder_20261203-145046.wav = EQ OFF (6.1 s, RMS -23.3 dBFS, peak -3.1, 0% clipped; energy <300 Hz 28%, 300-500 36%, 500-1k 24%, 1-2k 4.7%, 2-3k 0.4%); 145202.wav = EQ ON (7.8 s, RMS -23.2, peak -0.8, 0% clipped; <300 18%, 300-500 30%, 500-1k 35%, 1-2k 7.7%, 2-3k 1.6%). EQ ON is brighter and peaks hotter (-0.8 dBFS). Both clean; Sal: both "seem fine". Default stays OFF (decision 2026-11-29); toggle stays "experimental".
- Tail cut-off recheck: needs an on-air over (not bench); carry to "First on-air contact" step.
- Remaining checks: ALL VERIFIED 2026-12-03 (Tap to talk; qso.freedv.org Version "SkipZone Comms" + Message edits; Settings > Headphones). Commit next, then User-Guide draft, then FARGAN re-warm + tail recheck (Sal: "Lets do it" to all).
Build status: Cmd+B clean after tap-to-talk and after the Reporter/headphones batch (only the 5 old warnings). Frequencies sheet edits: Cmd+B clean too (2026-12-03). Whole batch builds; nothing on the iPhone yet.

## Update Rule (read first)
- Claude reads this file FIRST at the start of every chat.
- Claude counts Sal's prompts. After every 4th prompt, Claude rewrites this whole file (never a partial diff), resets the counter to 0, and says "handoff.md updated" in one line. Also on "wrap up" / session end.
- Bump the Date each rewrite; bump Session only when a new chat starts.
- If something looks stale or contradictory, flag it under Open Questions; don't guess.
- This file wins over other notes unless Sal says otherwise.
- Dated backups (cp -n, check the name is free) before editing important files. Swift backups: SkipZoneComms/backup/. C helper backups: Spikes/backup/. Handoff/doc backups: backup/.

## Where We Stopped (pick up here) [2026-11-30]
0. **2026-11-30 COMMITTED: c75e1d1** "Settings tab (was Station); Radio setup tips at top; radio tips v3" (23 files). First try failed on a stale empty .git/index.lock dated 2026-11-29 17:12; Sal removed it and the commit went through.
0b. **Session 5 loose end (a), in progress:**
   - QMX VOX values recorded (VOX On, Threshold 0, Hold Time 10 = 1.0 s); Claude recommended keeping Threshold 0.
   - RadioTipsView.swift QMX section: old single VOX row split into VOX / VOX Threshold / VOX Hold Time rows (backup RadioTipsView-20261130). **VERIFIED on iPhone 2026-11-30** (Sal: "Yes", red TX arrows). Not committed yet.
   - QMX CAT timeout was 120 s; Sal set it to **Disabled** 2026-11-30 (QRP Labs: disable with VOX; also avoids clipping the EOO when an over hits the app's 2-minute timeout). **Bench PTT check VERIFIED** (keys and drops back cleanly).
   - RadioTipsView CAT timeout row now "Disabled (ours was 120 s)" + reason (backup RadioTipsView-20261130b). **VERIFIED on iPhone.**
   - **Commit pending** ("Radio tips: QMX VOX threshold/hold and CAT timeout (disabled) recorded"). First try failed: Sal's new Terminal was in ~ (not a git repository); needs `cd` into the repo first.
   - **Commit 5f3cef6 DONE** (2026-12-02).
   - Mac Digirig input value: DROPPED (Sal, 2026-12-02: "not building for the Mac, just iPhone"). Loose end (a) CLOSED.
   - **Now on loose end (b):** FT-891 keys on app audio with VOX off.
     - Checked 2026-12-03: menu 16-16 VOX SELECT = MIC; FUNCTION-1 VOX = **OFF**. Radio VOX RULED OUT.
     - Leading hypothesis: the Digirig. Digirig's DR-891 model (FT-891-specific) has a built-in VOX fallback that keys PTT on RIGHT-channel audio (digirig.net DR-891 setup manual; Digirig forum). Our TX output is stereo, so the right channel would trigger it. Digirig Mobile itself is documented as RTS/CAT PTT only.
     - **ANSWERED 2026-12-03 (Sal): it's a Digirig DR-891**, not a Digirig Mobile. Keying = DR-891's documented right-channel VOX fallback (matches every symptom; not separately proven by a left-only test). Loose end (b) effectively SOLVED.
     - RadioTipsView FT-891 "Connection" + "Keying" rows updated for the DR-891 2026-12-03 (backup RadioTipsView-20261203). **NOT built/run yet: Sal wants to batch more changes before the next Cmd+R.** Not committed.
1. **Settings rename work (verified 2026-11-29; committed c75e1d1 2026-11-30):**
   - Tab rename STATION → **SETTINGS** (gear icon `gearshape`), screen title "Settings".
   - **"Radio setup tips"** promoted to the TOP of Settings as a highlighted orange card (book.fill icon in an orange rounded square, bold title, caption "Settings for the QMX and FT-891, TX level, bench testing. Start here.", row background orange 12%). Old More > "Radio tips" link commented out.
   - RadioTipsView.swift (new file, untracked) title "Radio setup tips"; section "TX audio level (Settings > Transmit)".
   - User-facing "Station" → "Settings" in SetupView (radio tip box: "More in Settings > Radio setup tips."; "You can change this anytime in Settings."), LiveRxView PTT disabled reasons, CommsCards frequency sheet footer ("type it in Your frequency above or in Settings"), MapView Reporter-off line, CallsignInfoView footer.
   - Kept on purpose: `Section("Station")` in Settings (callsign/grid = your station), SetupView "Station callsign (club or control operator)", LogExport "Station W6SAL". Struct name StationView and all setting keys unchanged.
   - Backups: ContentView-20261129, CallsignInfoView-20261129, MapView-20261129, StationView-20261129d, SetupView-20261129b, LiveRxView-20261129b, CommsCards-20261129b, RadioTipsView-20261129c (plus earlier -20261129 / -b).
2. Done 2026-11-30: commit (see #0).
3. After the Session 5 loose ends, Session 6 is the **aesthetics pass** (Sal's plan: new chat). Bring screenshots of each tab (COMMS idle / receiving / transmitting, MAP, LOG, SETTINGS, Radio setup tips, Setup flow) so the new chat sees the current look.

## Session 4 summary (2026-11-29)
- **Receive overload found and fixed (bench):** FreeDV "From Radio" WAV showed RMS -1 dBFS, 37% samples clipped. Digirig input on the Mac was +8.0 dB in Audio MIDI Setup; Sal lowered it (FreeDV Level meter ~1/3).
- **Decoded clipping root cause:** FreeDV desktop Speaker Level was +20 dB; at 0 dB the decoded voice is clean (-23 dBFS RMS, 0% clipped).
- **DECISION (Sal):** don't depend on desktop FreeDV settings (can't control other operators); improve the app's own TX side.
- **Mic processing built + verified (commit 502ec68):** LiveTx.swift processMic at 16 kHz: 100 Hz Butterworth high-pass → AGC to -20 dBFS RMS (gain -12..+18 dB, ~20 ms down / ~1 s up, holds below -55 dBFS) → peak limiter -3 dBFS. Mic readout under the PTT button while transmitting (in → out dBFS, AGC gain, bar with green target band, red if peaks hit -1 dBFS). Toggle "Mic AGC + limiter" (micAgcOn, default ON).
- **Presence EQ tried and rejected:** low shelf 250 Hz -3 dB + peak 3 kHz +6 dB. Sal: "That sounds nothing like me. Yikes." Now default OFF, labeled experimental (micPresenceOn). Lesson in Gotchas.
- **W6SAL DECODED OVER THE AIR** after a live PTT over, once the FT-891 ATT was ON. Missing callsign = receiver front-end overload on the bench, not the app. The tail cut-off was very likely the same cause (no repeat seen since; recheck on air).
- **Reporter "Transmitting" (commit 21ba32d):** ReporterConfig.rxOnly was still true; set false. Verified on qso.freedv.org: W6SAL row, "SkipZone Comms 0.1", RADEV1, Transmitting during PTT, Last TX time recorded.
- **Headphone picker fixed (commit 763113d):** visible AVRoutePickerView icon (40x40, top-right of the Listening On tile; old invisible overlay commented); prepareSessionForPickerBlocking deactivates the session before .playAndRecord + A2DP so Bluetooth returns after a .multiRoute TX over. Verified before and after PTT.
- **First on-air try:** QMX on antenna, 14.236 USB, 5 W; CQs + Reporter chat, no reports. Sal not worried; deferred.
- **Radio tips (v1 → v3):** RadioTipsView with per-radio sections; each setting tagged TX (red arrow up), RX (green arrow down) or TX + RX (blue both arrows), Key row at top. Sal's rule: use frequency wording only for sideband ("LSB below 10 MHz, USB above 10 MHz; channels near 5.3 MHz use USB"), never mix band names with frequencies. Setup radio step has a short tip box.
- **Settings rename + Radio setup tips promotion** (see Where We Stopped #1; uncommitted).

## Phase 2 status (TX) [bench-proven]
- Plan: docs/Phase2-TX-Plan.md (TX-0 → TX-4, safety rules; "Proven on the bench" section).
- TX-0 DONE (ae2dd4e): on-device encoder szc_rade_encode_file.c/.h (adapted from rade_c rade_tx_wav.c, BSD notice kept) + EOO callsign via freedv-backend rade_text; 1 s silence after EOO required.
- TX-1 DONE (b0e92be): file + 1 kHz tone to the radio (TxPlayback.swift: .multiRoute, refuses unless outputs are radio-like, hardware-rate stereo, TX level + soft limiter, screen awake).
- TX-2a DONE (ec5908f): streaming szc_tx (szc_rade_tx_stream.c/.h).
- TX-2b DONE (c7db244): live press-and-hold PTT, "Quiet the iPhone" alert on first press, 2-minute timeout, stops if you leave COMMS, enabled only with a valid callsign + setup license step.
- Mic chain (502ec68), Reporter TX (21ba32d), picker (763113d): see summary.
- TX-3 polish: radio tips DONE (c75e1d1); "tap to toggle" PTT NOT done.
- TX-4 first on-air two-way contact: NOT done.
- Current TX chain: iPhone built-in mic → 16 kHz → 100 Hz low-cut → AGC → -3 dBFS limiter → szc_tx (RADE V1) → TX level (txLevelDb, default 0) → soft limit → hardware-rate stereo → USB → radio VOX keys it → release: szc_tx_end (EOO with callsign) + 1 s tail → wait until played → restore RX session.

## RADIO SETTINGS (bench, as of 2026-11-29; mirrored in Radio setup tips)
### QRP Labs QMX mini (USB-C to iPhone)
- Mode USB above 10 MHz, LSB below 10 MHz (5.3 MHz channels USB). Never Digi for RADE (Digi keys only on single-tone signals).
- **Menu > SSB > Input = USB (NOT Auto).** THE fix (Sal, 2026-11-27).
- **VOX On, VOX Threshold 0, VOX Hold Time 10** (Sal read off the radio 2026-11-30). Per QRP Labs SSB beta notes: threshold = % of full-scale USB audio (0 = keys on any audio); hold = tenths of a second (10 = 1.0 s, covers the app's 1 s post-EOO tail). Trade-off of 0: stray iPhone sounds can key TX (the app's "Quiet the iPhone" alert covers it). Optional untested idea: Threshold ~10 for margin; only if it keys just as cleanly on a bench test.
- CAT timeout: **Disabled** (was 120 s; changed 2026-11-30). QRP Labs: disable with VOX. Reason for us: the app's TX timeout is also 2 min, and the EOO + 1 s tail go out after it, so a 120 s radio timeout could clip the callsign. Refs: CAT manual https://qrp-labs.com/images/qmx/manuals/cat_1_04_001.pdf
- TX AGC/EQ in SSB menu: left at defaults.
- If USB audio goes silent or acts stuck: power-cycle, then replug USB.
- Receive: AGC must stay ON (off = no audio to the computer). Defaults: AGC On, Threshold S 8, Slope 80, Noise filter 10, Hang time 80, Smooth samples 50, Recovery 10 dB/s, Sample blocks 2, AGC Display On, 3 dB per bar.
- USB audio 48 kHz 2 ch; no input volume control on macOS/iOS.
- Refs: https://qrp-labs.com/qmxp/ssbbeta.html ; operation manual 1.04 https://qrp-labs.com/images/qmx/manuals/operation_1_04_003.pdf ; CAT https://qrp-labs.com/images/qmx/manuals/cat_1_04_003.pdf

### Yaesu FT-891 + Digirig DR-891
- Plain USB (not DATA) on 14.245.000 for the bench.
- 11-05 SSB MIC SELECT = REAR; 16-01 HF SSB PWR = 5 W for the bench. Revert after bench work.
- **ATT ON when it's the receiver on the bench** (front-end overload otherwise; this is what hid W6SAL).
- Processor / noise reduction off for RADE.
- VOX OFF (FUNCTION-1), 16-16 VOX SELECT = MIC (checked 2026-12-03), yet it keys whenever audio arrives (and only then). Radio VOX ruled out; leading hypothesis = Digirig right-channel VOX fallback (see Where We Stopped 0b).
- Dummy load for all TX tests.

### FreeDV 2.4.1 on the Mac (reference receiver only)
- RADEV1. Hamlib Yaesu FT-891 38400, CAT PTT, "Use USB/LSB instead of DIGU/DIGL", Rig Control "No frequency or mode changes".
- Digirig input gain down from +8 dB (exact final value not recorded). Speaker Level 0 dB. FDV Reporting OFF during bench tests.
- Record "From Decoder" (decoded) not "From Radio" (raw) to judge voice quality.
- "unk" = sideband label with no CAT, not a callsign.

### iPhone (SkipZone Comms)
- TX audio level 0 dB works on both radios. Mic AGC + limiter ON. Presence EQ OFF.
- Keep iPhone volume up when transmitting; silence system sounds (app reminds on first PTT).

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
- 2026-11-27: TX timeout 2 min; built-in iPhone mic first. GOAL: any radio with a sound card; keying by radio VOX (no USB serial CAT on iPhone without MFi/DriverKit). Check the radio's TX audio source first on every new radio.
- 2026-11-29: Don't rely on desktop FreeDV settings; fix things on the app's TX side. No EQ with RADE (presence EQ off by default).
- 2026-11-29: Radio wording: frequency OR band, never mixed; sideband rule stated by frequency.
- 2026-11-29: "Radio setup tips" is the app's user guide: top of Settings, visually prominent.
- 2026-12-03: Separate comprehensive "User guide" tile goes right below Radio setup tips (built in Session 6 from docs/User-Guide.md).
- 2026-12-03: TX level advice = start at 0 dB on both radios. Wired/USB outputs stay muted for decoded speech (safety). PTT wording follows hold/tap mode.
- 2026-12-03: Credits stay consistent (no "used with permission" on any single credit). Reporter version string = "SkipZone Comms" (no number).
- 2026-12-03: Mac-side settings are out of scope (iPhone only).

## Done (earlier sessions, short)
- 2026-11-14/15: PLT blessing (Peter Marks VK3TPM); Route Probe dual-audio proof; license audit; iPhone libs.
- 2026-11-24: on-device decode; first live on-air RADE sync (QMX, 7.1815 LSB).
- 2026-11-25: two-radio receive bench test; audio trim/EQ/presets; waterfall; Reporter client; EOO callsign decode; Map + game mode; D1-D8 UI pass; contact log + ADIF/CSV; flags; callsign lookup; first-run setup.
- 2026-11-27: TX-0, TX-1, TX-2a, TX-2b; QMX SSB Input fix.
- 2026-11-29: mic chain, W6SAL over the air, Reporter Transmitting, picker fix, radio tips, Settings rename.
- 2026-11-30: Settings rename + Radio setup tips committed (c75e1d1).

## App Code Map (SkipZoneComms/SkipZoneComms/, synced folder: new files auto-compile)
- ContentView.swift (tabs incl. SETTINGS, Reporter resume, background loop, setup cover); MyApp.swift.
- LiveRx.swift (receiver, audioSessionQueue, session helpers incl. prepareSessionForPickerBlocking); LiveRxBackground.swift; LiveRxView.swift (COMMS screen, PTT orchestration, mic readout, timeout).
- LiveTx.swift (live TX + mic chain: processMic, micHpf, biquads, resetMicProc, readMicMeter).
- TxPlayback.swift (TX route, file/tone playback, txSoftLimit, kTxLevelDb).
- TxTest.swift, StreamTest.swift, DecodeTest.swift, DecodeTestView.swift (Diagnostics).
- CommsCards.swift (LastHeardCard, FrequencyTile/Sheet, HeadphonesTile + RoutePickerButton, PTTState/PTTButton).
- StationView.swift (= Settings screen: Radio setup tips card, Station, Transmit, Display, More/Diagnostics), RadioTipsView.swift (Radio setup tips; SettingSide tx/rx/both helpers), SetupView.swift.
- Waterfall.swift, AudioPresets.swift, DisplayFormat.swift, Reporter.swift, StationMap.swift, MapView.swift, MapEffects.swift, Maidenhead.swift, ContactLog.swift, LogView.swift, LogExport.swift, CallsignCountry.swift + cty.dat, CallsignLookup.swift, CallsignInfoView.swift, Keychain.swift.
- Bridging header: szc_rade_decode_file.h, szc_rade_rx_stream.h, szc_callsign.h, szc_rade_encode_file.h, szc_rade_tx_stream.h.
- C helpers: Spikes/ios-build/helpers/. Build `zsh Spikes/ios-build/build-ios.sh` after any helper change, then Cmd+R.
- docs/: Phase0-Audio-Matrix.md, License-Audit-rade_c.md, Phase1-Bench-Test-FT891-to-QMX.md, Phase2-TX-Plan.md.

## Settings keys (UserDefaults / @AppStorage)
stationCallsign, stationGrid, stationFrequencyMHz, stationMessage, reportingOn, gridDigits; timeShowUTC, unitsMetric; inputTrimDb, speechVolumeDb, eqBassDb, eqMidDb, eqTrebleDb; commsDetailsOpen, commsAudioOpen; setupComplete, licenseMode, quietAcknowledged; callsignLookupOn, hamqthUsername (password in Keychain "hamqth"); txLevelDb, micAgcOn, micPresenceOn; mapBand, mapSameFrequency; callsignGridCache.

## Licensing and Credits (for the Acknowledgements screen, still to build)
- rade_c / radae (BSD-2), Opus/LPCNet/FARGAN (BSD), KISS FFT (BSD-3): David Rowe VK5DGR, FreeDV PLT, Peter Marks VK3TPM, Xiph.Org.
- freedv-backend rade_text + LDPC (BSD-2, Mooneer Salem K6AQ). Don't copy freedv-backend SocketIoClient.cpp (GPL/LGPL).
- cty.dat: Jim Reisert AD1C, with permission. HamQTH ("Data provided by HamQTH.com"), callook.info (FCC data).
- Lee BX4ACP's RADE_decode (LGPL): nothing copied.

## FreeDV Reporter protocol (short)
wss://qso.freedv.org/socket.io/?EIO=4&transport=websocket; "40{auth}" role report, callsign, grid_square, version "SkipZone Comms" (was "SkipZone Comms 0.1" until 2026-12-03), rx_only false, os, protocol_version 2; events freq_change, tx_report, message_update, rx_report. One row per callsign.

## Next Steps (first step only is required)
1. Tap-to-toggle PTT (item c) CODED 2026-12-03, not built yet: kPttTapToggle "pttTapToggle" (default false) in CommsCards.swift; PTTButton `tapToggle` (tap mode acts on lift: idle tap → onPress(true), other tap → onPress(false)); LiveRxView passes it; Settings > Transmit "Tap to talk" toggle + caption. pttDown/pttUp, timeout, leave-COMMS stop unchanged. Backups CommsCards/LiveRxView/StationView-20261203. **Cmd+B: builds, 0 errors** (2026-12-03). Not on the iPhone yet; not committed.
2. Reporter RX callsign "--": Sal's qso.freedv.org screenshots (2026-12-03) show "--" is normal for any station not decoding a callsign (only JF0IUX showed one). Overwrite-by-blank-report hypothesis can only be checked on air. Moved to "recheck on air".
3. CODED 2026-12-03 (Sal approved all four), not built yet:
   a. Reporter.swift version "SkipZone Comms 0.1" → "SkipZone Comms" (old line commented). LogExport ADIF PROGRAMVERSION "0.1" left alone.
   b. Settings > FreeDV Reporter: message field now LabeledContent "Message" + caption "Shows in the Message column on qso.freedv.org..." (field already existed: key stationMessage, default "SkipZone Comms (iPhone)", sends message_update on change).
   c. CommsCards.swift: `openRoutePicker()` (@MainActor free func; one hidden AVRoutePickerView kept in the key window, presses its internal UIButton via sendActions). HYPOTHESIS: test on iPhone and iPad (iPad popover anchors at window center). HeadphonesTile: whole tile tappable (contentShape + onTapGesture), corner icon kept as fallback. Also applies to the Setup screen tile.
   d. Settings: new "Headphones" section above Transmit: current output (icon, name, "Decoded voice plays here" / "Muted..."), "Choose headphones" button → openRoutePicker(); refreshes every 1 s; never touches the audio session.
   Backups: CommsCards-20261203b, StationView-20261203b, Reporter-20261203b. Cmd+B clean (Sal, 2026-12-03).
4. Frequencies sheet (CommsCards.swift FrequencySheet) CODED 2026-12-03 (Sal approved), not built yet: header "Type any frequency"; filled .borderedProminent button "Use <typed> MHz" / "Type a frequency first" (customButtonTitle); keyboard-bar "Use" button; new footer "Or tap a FreeDV calling frequency below..."; VHF footer reworded; row(): band/MHz/mode .lineLimit(1).fixedSize(), note lineLimit 2 trailing. Backup CommsCards-20261203c.
4b. Frequencies sheet VERIFIED on iPhone 2026-12-03 (no wrapping at large text). Sal then asked: sort HF list strict low to high, highlight 14.236. CODED 2026-12-03: ForEach over freedvCallingHF.sorted by mhzTextToHz (array data unchanged); "Most used" row gets blue 12% row background + bold blue note. Backup CommsCards-20261203d. VERIFIED on iPhone 2026-12-03.
5. After that: one Cmd+R test of the whole batch (list at top), then commit. Cmd+R done 2026-12-03; testing in progress.
5a. **GUIDE DECISIONS (Sal, 2026-12-03):** (1) TX level: start at 0 dB; change Settings > Transmit caption "QMX: start at +6 dB" → "Start at 0 dB on a dummy load and keep the ALC barely moving." (Session 6). (2) Wired headphones: keep the safety mute rule; document it (Bluetooth or iPhone speaker). (3) Tap-mode wording follows the mode: PTT alert, Transmit caption, "Talk now; release..." message (Session 6). Guide review box updated.
5b. **docs/User-Guide.md DRAFTED 2026-12-03** (15 sections + note from Sal; feature inventory taken from code by an Explore agent; review box at top with 3 decisions: TX level caption conflict (+6 vs 0 dB), wired headphones show Muted, hold/release wording in tap mode). Awaiting Sal's review.
   - Session 6 UI text fixes found by the inventory (ask before changing): Setup welcome "soon talk back"; Settings Transmit caption "QMX: start at +6 dB" vs tips 0 dB; tap-mode wording (PTT alert "press and hold again", Transmit caption "Hold HOLD TO TALK", start message "release to send"); "Back to receive" shown even when RX was off; Setup "Start listening" doesn't start RX; COMMS default "tap Start" vs button "Start receiving"; Frequencies HF footer "(60 m is USB)" mixes band + sideband rule; Callsign sheet footer "Turn on callsign lookup" vs toggle "Look up names online"; privacy wording differs (Setup vs Settings); MAP "1 stations"; "can't read the radio's dial yet"; Diagnostics developer text ("Phase 0", "TX-1", hardcoded W6SAL, Mac/QMX-only prompts); ADIF PROGRAMVERSION "0.1" (kept on purpose); LiveTx comment says presence EQ default on (code is off).
6. NEW REQUEST (Sal, 2026-12-03): a comprehensive **User guide** tile right below Radio setup tips in Settings, covering every feature and nuance. Must include: (a) note that the app is built to key the radio with VOX and has only been tested on the QRP Labs QMX mini and the Yaesu FT-891 (with Digirig DR-891); (b) a simple explanation + math of why RADE gets through better than SSB at low power. Plan (Sal OK'd 2026-12-03): finish the test checklist + commit first; draft guide text as docs/User-Guide.md for Sal's review; build the in-app screen in Session 6 after the polish pass so names/screens match.
   - Power math (sourced, simulation-based, NOT a guarantee): David Rowe Dec 2024 ASR tests: 10% word error rate at 3 dB SNR for RADE vs 12 dB for SSB (~9 dB), plus ~5 dB PAPR advantage at equal peak power → ~13-14 dB total. 100 W / 5 W = 20x = 13 dB. So "5 W RADE ≈ 100 W SSB" is roughly supported in simulation on modeled channels. June 2024 on-air test: ~5 dB more power delivered than SSB at the same PA. Sources: https://freedv.org/david-dec-2024-testing-rade-with-automatic-speech-recognition/ ; https://freedv.org/davids-freedv-update-june-2024/ ; https://freedv.org/radio-autoencoder/
   - Wording note: it's not "compression". Two reasons: the neural receiver recovers speech at lower SNR, and RADE's steady signal carries more average power for the same peak than SSB voice.

### Session 5: Small loose ends (one at a time, in this order)
a. Record Sal's exact QMX VOX threshold/hold and CAT timeout, plus the Mac Digirig input value; put the numbers in Radio setup tips + RADIO SETTINGS here.
b. FT-891 keys with its VOX switch off: find what's keying it (menu settings to read off the radio, Digirig cable/jumper); document in Radio setup tips.
c. Tap-to-toggle PTT for long overs (option in Settings > Transmit; keep press-and-hold as default; 2-minute timeout still applies). Ask Sal before coding.
d. DONE 2026-12-03: Reporter RX callsign "--" (normal; recheck on air); FARGAN re-warm (closed, matches reference). Tail cut-off recheck moved to the first on-air contact.

### Session 6: Front end polish + getting ready to ship
- Sal's definition of polish (2026-11-29): "it looks slick, has intuitive flow and people feel empowered to use it."
- Bring screenshots of every screen (COMMS idle/receiving/transmitting, MAP, LOG, SETTINGS, Radio setup tips, setup flow).
- Visual: color, type, spacing, PTT button, tiles, waterfall, card styles, dark mode, iPad layout.
- Flow: first run → setup → first decode → first transmit; empty states; error messages that say what to do next.
- Ship: original app icon (no FreeDV logo), Acknowledgements screen, privacy policy on salmancuso.com, App Store screenshots + description, App Review prep (mic, local network, location usage strings), domain/trademark checks, App Store Connect name reservation, TestFlight beta (club friends).

### After that
- First on-air two-way RADE contact (better band time, more power or FT-891 on the antenna), then email Peter Marks VK3TPM for the alternative software listing.

## Open Questions (who said what)
- QMX VOX values and CAT timeout answered 2026-11-30. Mac Digirig input value dropped 2026-12-02 (iPhone only).
- FT-891 keys with its VOX switch off: what's keying it?
- Is the tail cut-off fully gone? (Likely the bench overload; recheck on air.)
- HamQTH setup in onboarding or only Settings? (asked 2026-11-25, unanswered)
- Xcode warnings seen 2026-12-03 (all pre-existing files, none from today's edits): LiveRx "Capture of 'rx' with non-Sendable type 'OpaquePointer' in a '@Sendable' closure"; LiveTx same for 'tx' (x2); Reporter "Result of call to 'withLock' is unused"; TxPlayback "Consider using asynchronous alternative function"; project "Update to recommended settings". Not blockers; candidates for a cleanup pass before ship (ask Sal first).
- Lee BX4ACP collaboration; Peter's iPhone dead ends; domain/trademark; repo out of iCloud; GitHub remote ("upstream is gone"); Xcode recommended settings.

## Environment
- Mac: Apple Silicon MacBook Pro, Xcode 27.2, iPhoneOS 27.2 SDK, FreeDV 2.4.1. iPhone 16 Pro Max "W6SAL" (iOS 27.0.1); iPad.
- Radios: QMX mini, FT-891 + Digirig DR-891 (corrected 2026-12-03; earlier notes said "Digirig Mobile"), dummy load. Headphones: AirPods Pro, Bose NC 700.
- Repo: ~/Documents/Personal/Sal/programming/SkipZoneComms (main, iCloud-synced). Last commit: c75e1d1 (Settings rename + Radio setup tips, 2026-11-30).

## Gotchas Learned
- Bench overload: two radios inches apart can overload the receiver front end and the computer input → smeared waterfall, missing EOO callsign, clipped tail. Fix: receiver ATT on, computer input gain down, FreeDV Speaker Level 0 dB.
- RADE + EQ: the neural vocoder rebuilds the voice; EQ changes who you sound like. Feed it clean, leveled, natural speech.
- QMX SSB from USB audio: Menu > SSB > Input = USB, not Auto. Check the TX audio source first on any new radio.
- Cmd+B only builds; Cmd+R installs and relaunches on the iPhone.
- New Terminal windows open in ~ ("not a git repository"): always `cd` into the repo before git commands.
- A locked screen suspends the app; keep the screen awake while transmitting/testing.
- RADE receivers need ~1 s of audio after the EOO.
- After a .multiRoute TX session, deactivate the session before restoring .playAndRecord or Bluetooth won't come back.
- Invisible overlays (opacity 0.02) over AVRoutePickerView are unreliable; use a visible picker icon.
- Reporter: rx_only true makes the site ignore tx_report.
- Member import visibility: every new Swift file imports each module it uses.
- Swift exclusivity: don't read and write the same optional var in one statement.
- AVAudioConverter streaming: pointer flag + .noDataNow.
- Backups: cp -n and check the name is free.
- Stale .git/index.lock (2026-11-30): "Unable to create index.lock: File exists" → check `ls -la .git/index.lock`; if it's old and 0 bytes and no git is running, `rm .git/index.lock` and retry. Likely cause: a git command from Claude's sandbox or iCloud sync dying mid-run. Claude: in the sandbox, use read-only `git --no-optional-locks status/log` only; Sal runs all writes.
- Web fetch is OFF in this workspace; WebSearch works. Sal runs builds and git.
- Large frequency offsets make RADE lock on shifted carriers: match radios exactly.
- FreeDV Start Modem with Hamlib can flip the FT-891 to DATA: use "No frequency or mode changes".

## Related Project: JS8 Mobile / SkipJS8
- ~/programming/js8-mobile (not mounted). QMX in Digi mode keys on audio automatically; SkipJS8 TX level ~90. Lessons: one serial audio queue; TX stereo at hardware rate; repos out of iCloud.
