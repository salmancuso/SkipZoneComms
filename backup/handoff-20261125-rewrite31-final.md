# SkipZone Comms handoff.md
Session: 2 (same chat, continued 2026-11-25)
Date: 2026-11-25 (rewrite 31, ~21:35 local)
Prompts since last update: 0

## Rewrite 31: D7a VERIFIED + COMMITTED; D7b WRITTEN (first build failed, fix applied)
- Sal downloaded cty.dat (107 KB, 346 entities) into SkipZoneComms/SkipZoneComms/ (bundled via the synced folder; works).
- D7a verified (Sal: "Looks great") + committed ("D7a offline country + flags from cty.dat (AD1C, with permission)"): CallsignCountry.swift (parseCty, ctyEntity longest-prefix + exact "=CALL" + portable handling, callsignCountry, flagPrefix, flagEmoji incl. England/Scotland/Wales tag flags, dxccPrimaryToISO for 343/346 entities; 1A, 1S, BS7 show 🌐). Flags on Last heard ("🇺🇸 US United States"), Map card, Log rows. Station credit line for AD1C. Backups CommsCards-20261125e, MapView-20261125d, LogView-20261125c, StationView-20261125g.
- Sal has a HamQTH account.
- D7b WRITTEN: Keychain.swift (keychainSave/Read/DeletePassword; service com.salvatorepuccimancuso.SkipZoneComms, account "hamqth"); CallsignLookup.swift (CallsignInfo Codable; cache in Caches/callsign-lookup-cache.json, 30 days / 1 day not-found; callook.info JSON for US-type codes; HamQTH v1 XML API xml.php login → session_id ~50 min, lookup with prg=SkipZoneComms, retry once on expired session; regex-free tag extraction; no street addresses; bearingDegrees + compassPoint); CallsignInfoView.swift (sheet: name, flag + location, grid, distance + bearing, SNR, last heard, QRZ.com link, source credit incl. "Data provided by HamQTH.com"). LastHeardCard: onTap opens the sheet; place line "Name · City". LiveRxView looks up each new lastCallsign. Station > Callsign lookup: toggle, HamQTH username (AppStorage), password (Keychain), "Save and test HamQTH login". Backups CommsCards-20261125f, LiveRxView-20261125q, StationView-20261125h.
- APIs written from memory (web fetch disabled); verify on device.
- Build error 1: "Overlapping accesses to 'c'" in hamqthURL (optional URLComponents read+write in one statement) → fixed with guard var c + local encoded string.

## Rewrite 30: D6b VERIFIED + COMMITTED; D7a started (cty.dat)
- D6b verified (Sal: "yes", file arrives). Added pre-filled share subject ("SkipZone Comms log: W6SAL, 9 contacts (last week, ADIF)") + message (format, count, UTC date span, station). Sal: "Looks great." Commit confirmed ("D6b log export..."). Backup LogExport-20261125.
- D7 split: D7a offline flags/country from callsign prefix (cty.dat); D7b online name/location (callook.info US, HamQTH worldwide w/ Keychain login, cache) + callsign info screen.
- cty.dat licensing: no license published on country-files.com (searched 2026-11-25). PERMISSION: Sal says Jim Reisert AD1C has given him permission to use cty.dat (Sal, 2026-11-25). Keep that email; credit "Country files by Jim Reisert, AD1C (country-files.com)" on the Acknowledgements screen.
- Web fetch is disabled in this workspace, so Claude can't download cty.dat. NEXT step given to Sal: download it into the synced app folder (SkipZoneComms/SkipZoneComms/cty.dat) so Xcode bundles it. Then Claude writes the parser + DXCC-entity → ISO flag mapping.

## Rewrite 29: custom freq + D6a VERIFIED, D6a COMMITTED; D6b WRITTEN (not yet built)
- Custom frequency entry verified (Sal: "Yup").
- ADIF finding (2026-11-25): FREEDV is an official SUBMODE of DIGITALVOICE since ADIF 3.1.6 (adif.org 3.1.6/3.1.7 change logs). No RADE submode, so "RADE V1" goes in COMMENT.
- D6a verified + committed ("D6a contact log: JSON storage, LOG button, LOG tab, add/edit form"): ContactLog.swift (nonisolated LogContact Codable struct; contact-log.json in Documents; load/save/add/update/delete; makeContactDraft prefills from Last heard + current freq + my call/grid; hzToMHzText). LogView.swift: day-grouped list (Local/UTC), swipe delete, tap edit, + new; ContactEditView form (callsign, time DatePicker in chosen zone, name, their grid, freq with live band/sideband, SNR, RST sent/rcvd, notes). LastHeardCard got optional onLog → LOG button; LiveRxView shows the form via sheet(item:). Backups LogView-20261125, CommsCards-20261125d, LiveRxView-20261125p.
- D6b WRITTEN: LogExport.swift (ExportFormat ADIF/CSV, ExportRange day/week/month/year/all via Calendar, contactsIn, makeADIF with header ADIF_VER 3.1.6 + fields CALL QSO_DATE TIME_ON FREQ BAND MODE=DIGITALVOICE SUBMODE=FREEDV RST_SENT RST_RCVD GRIDSQUARE NAME COMMENT NOTES STATION_CALLSIGN MY_GRIDSQUARE, makeCSV, writeExportFile to temp dir, LogExportView with counts per range + ShareLink). LogView toolbar Export button (top left). Backup LogView-20261125b.
- Remaining D: D7 callsign lookup + flags; D8 Hang Risk cleanup. Then E (Phase 2 TX).

## Rewrite 28: D5 + layout VERIFIED + COMMITTED; custom frequency entry WRITTEN (not yet built)
- D5 verified. COMMS order changed per Sal: title → Frequency/Listening tiles → Start/Stop → waterfall → HOLD TO TALK → Last heard → status/Details/Audio. Title back to "SkipZone Comms" (tab label stays COMMS). Sal: "Nailed it." Commit confirmed ("D5 PTT button (disabled), COMMS layout order, SkipZone Comms title"). Backup LiveRxView-20261125o.
- Custom frequency (Sal): FrequencySheet now starts with a "Your frequency" section (decimal pad, prefilled with current freq, comma or dot accepted, live "20 m · USB" hint or orange "not inside a ham band" warning, "Use this frequency" saves stationFrequencyMHz + reporterSetFrequency). Footer: calling frequencies are common meeting spots, not rules. Keyboard Done button added. Backup CommsCards-20261125c.
- D6 plan proposed (awaiting OK after this): JSON-file log (Codable structs, no SwiftData classes), LOG button on Last heard card prefills call/freq/mode/SNR/grid/UTC time, LOG tab grouped by day with edit/delete, ADIF/CSV export by range via share sheet. Confirm ADIF MODE/SUBMODE for RADE first.

## Rewrite 27: SETUP VERIFIED + COMMITTED; D5 WRITTEN (not yet built)
- Setup flow verified (Sal: "Good job on the initial question/instructions"). Sal confirmed commit "D4 COMMS layout, first-run setup, inclusive wording" (hash not captured). Sal will edit Project Instructions to drop Scout/JOTA wording himself.
- D5 WRITTEN: PTTButton in CommsCards.swift (mic icon, "HOLD TO TALK", dimmed + allowsHitTesting(false) until enabled; subtitle "Transmit is coming in a future update"; when enabled shows "PTT: radio VOX · ID <CALL> at end of over"). Placed on COMMS right under the waterfall (LiveRxView reads stationCallsign). Station gets a "Transmit" section: PTT method = Radio VOX (placeholder) + note. Backups LiveRxView-20261125n, CommsCards-20261125b, StationView-20261125f.
- Remaining D: D6 log + LOG tab + ADIF/CSV export; D7 callsign lookup + flags; D8 Hang Risk cleanup. Then E (Phase 2 TX planning).

## DECISION 2026-11-25 (Sal): INCLUSIVE AUDIENCE. The app is for anyone interested in ham radio, NOT a Scout tool. Never put "Scout", "Scouts", "JOTA" or "Jamboree" in the app, its docs, store listing, mockups or handoff. Say "new operators", "club stations", "field days", "anyone getting into the hobby" instead. Removed from AudioPresets ("Noisy rooms and field days"), SetupView (control operator example = "a new operator at a club station"), mockups, and this file. Note: the original kickoff brief (Project Instructions) still mentions Scouts/JOTA in its success criteria; Sal may want to edit that himself.

## SETUP FLOW WRITTEN 2026-11-25 (Sal: "Code direct"; not yet built): SetupView.swift (7 steps, fullScreenCover from ContentView while setupComplete == false; keys setupComplete, licenseMode, quietAcknowledged; reuses stationCallsign/stationGrid/gridDigits/reportingOn). Station > More > "Run setup again". Backups ContentView-20261125e, StationView-20261125e, SetupView-20261125, AudioPresets-20261125b.

## Rewrite 26: D4 COMPLETE (D4c + D4d verified). Commit of D4 requested, not yet confirmed.
- D4c verified (Sal: "Yes"): headphones tile shows Bose NC 700 · Connected; tap anywhere opens the picker.
- D4d verified (Sal: "Yup"): statusStrip (SYNC dot, SNR, input level, tuning warning "Tuning looks off (receiver reads N Hz)") always visible; detailsSection (DisclosureGroup, route line moved here, offset on header) and audioSection (preset drop-down Menu + sliders + Reset) collapse; open state in @AppStorage commsDetailsOpen / commsAudioOpen. Old statusCard/audioCard/presetPicker kept unused. Backup LiveRxView-20261125m.
- Idea offered (not done): hide distance on Last heard card when under 1 mile (own call shows "0 mi").
- NEW REQUEST (Sal, 2026-11-25): first-run SETUP flow: callsign, GPS permission (grid), and a required acknowledgment to turn off all iPhone system noises (before TX can go live), etc. Proposed steps: Welcome → License / control operator (e.g. club station) → Callsign + grid (GPS or typed) → Radio + headphones → Quiet the iPhone checklist (Silent mode, Do Not Disturb/Focus, keyboard clicks + lock sound off; all boxes required) → FreeDV Reporter consent → First listen (14.236). Station gets "Run setup again". Note: whether iOS system sounds would reach the radio during TX is UNVERIFIED (hypothesis; test in Phase 2); app can't read the silent switch, so it's an acknowledgment, not a check.
- D5 (PTT button, disabled until Phase 2) proposed; on hold behind the setup question.

## Rewrite 25: D4a + D4b VERIFIED; D4c WRITTEN (not yet built). D4a-D4c NOT committed yet.
- D4a verified (Sal: "yup"): RX keeps running across tabs.
- D4b verified (Sal: "Yes"): new CommsCards.swift with LastHeardCard (callsign, grid via live Reporter station or callsign→grid memory, SNR, time per Local/UTC, distance per units), FrequencyTile (freq · MHz · sideband · band) and FrequencySheet (FreeDV HF calling list + VHF/UHF ARRL calling list; FM rows reference-only; tap = save stationFrequencyMHz + reporterSetFrequency). Helpers: mhzTextToHz, sidebandFor (LSB < 10 MHz, 60 m USB), quickBandName (HF from hamBands + 6 m/2 m/1.25 m/70 cm), gridForCallsign, distanceMeters. Old status-card "Last heard" line commented out. Backup LiveRxView-20261125k.
- VHF/UHF calling frequencies checked 2026-11-25 against ARRL listings (arrl.org band plan / "Fishing for Contacts" PDF).
- D4c WRITTEN: HeadphonesTile in CommsCards.swift (icon via currentOutputIcon(), device name from speechOutputCheck().name, green "Connected" or orange "Muted: output is the radio"); RoutePickerButton stretched over the tile at opacity 0.02 so a tap anywhere opens Apple's picker (TO VERIFY: taps near the tile edges). Tiles side by side in an HStack (.fixedSize vertical). Old route-picker block commented out. Safety mute unchanged. Backups LiveRxView-20261125l, CommsCards-20261125.
- NEXT: Sal builds/tests D4c; then D4d (collapsible Details/Audio, presets drop-down, tuning wording "Tuning looks off (receiver reads N Hz)"); commit after D4.

## Rewrite 24: D3 DONE + VERIFIED; D2+D3 COMMITTED; D4a WRITTEN (build fix applied, not yet verified)
- D3 (Sal: "yes"): tabs COMMS (LiveRxView, title "COMMS"), MAP, LOG (new LogView.swift placeholder, ContentUnavailableView), STATION. Tests moved to Station > More > "Diagnostics (decode tests)" (NavigationLink to DecodeTestView). Old tab list kept as a comment in ContentView. Backups: ContentView-20261125c, StationView-20261125c, LiveRxView-20261125i.
- Sal confirmed commit of D2 + D3.
- D4 split: D4a keep RX across tabs; D4b Last heard card + frequency tile/quick-reference sheet; D4c headphones tile with real device name; D4d collapsible Details/Audio, presets drop-down, tuning wording.
- D4a WRITTEN: new LiveRxBackground.swift (global activeLiveRx: LiveRx?; liveRxBackgroundTick() = safety mute + 10 s Reporter rx_report; runLiveRxBackgroundLoop() started from ContentView .task; stopActiveLiveRx()). LiveRxView: onDisappear no longer stops RX (old code commented); sets/clears activeLiveRx on start/stop; onAppear re-syncs and skips prepareSessionForPicker while receiving; its rx_report moved (commented) to the background loop. Station > Diagnostics calls stopActiveLiveRx() on appear + note. Backups: ContentView-20261125d, StationView-20261125d, LiveRxView-20261125j.
- First build FAILED: "Property 'volume' is not available due to missing import of defining module 'AVFAudio'" → added `import AVFAudio` to LiveRxBackground.swift. Awaiting rebuild + test (start RX, visit MAP ~20 s, return).

## Rewrite 23: D2 DONE + VERIFIED on device 2026-11-25 (not yet committed)
- New file SkipZoneComms/DisplayFormat.swift: keys kTimeShowUTC ("timeShowUTC", default false = Local) and kUnitsMetric ("unitsMetric", default false = Imperial); parseReporterTime (strips the 6-digit fraction, then ISO8601DateFormatter), formatClock(date, utc:) (Local "12:27 PM" / "Nov 24, 12:27 PM"; UTC "20:27Z" / "24 Nov 20:27Z"), formatReporterTime, formatDistance(meters:, metric:) ("7,850 mi" / "12,634 km").
- StationView: new "Display" section (Local | UTC, Imperial (mi) | Metric (km), live example line). MapView: Last TX formatted, distance "N mi away" per setting. LiveRxView: Last heard time honors Local/UTC.
- Backups: StationView-20261125b.swift, LiveRxView-20261125h.swift, MapView-20261125c.swift. MISTAKE (owned): the older MapView-20261125b.swift (pre red-lines fix) was overwritten; current code is safe in git. Rule now: check a backup name is free before copying (cp -n).
- Sal: "Yes all works now."
- NEXT: D3 (tabs COMMS, MAP, LOG placeholder, STATION; Tests under Station > Diagnostics), with Sal's OK. Commit D2 at a checkpoint.

## Rewrite 22: D1 DONE + COMMITTED 2026-11-25
- D1 smooth waterfall: Waterfall.swift adds rowCount + readWaterfallRowCount() + LiveWaterfallView (polls every 50 ms, redraws only on a new row). LiveRxView uses LiveWaterfallView(); old 250 ms redraw commented out. Sal: "Smoother". Backups: SkipZoneComms/backup/Waterfall-20261125b.swift, LiveRxView-20261125g.swift.
- Optional later (touches audio path, so after D): smaller input tap buffer (now 4096 frames ≈ 85 ms at 48 kHz) so rows arrive evenly.
- COMMITTED (Sal confirmed): C2, C3, game mode, two fixes, D1. Commit hash not captured.
- Proposed D order (one step at a time, OK before each):
  - D2 Local/UTC + Imperial/Metric settings, shared time/distance formatters, applied to the Map card Last TX and distances.
  - D3 Tabs: COMMS, MAP, LOG (placeholder), STATION; Tests moves under Station > Diagnostics.
  - D4 COMMS layout: Last heard card, frequency tile + quick-reference sheet, headphones tile, collapsible Details/Audio, presets drop-down, tuning wording.
  - D5 PTT button (shown, disabled until Phase 2).
  - D6 Log storage + LOG tab + ADIF/CSV export by range.
  - D7 Callsign lookup + flags.
  - D8 Hang Risk cleanup (AVAudioSession calls off main).

## Rewrite 21: mockups LOCKED; Sal is starting D (UI pass) 2026-11-25
- Added since rewrite 20 (all in canvas row "Direction A v2"):
  - Online callsign lookup: Last heard card shows flag + country code + "Name · City/State, Country"; tap opens new A2-Callsign sheet (name, location, grid, distance + bearing, SNR, last heard, path mini-map, heard today, in log, LOG QSO, Open on QRZ.com).
  - Lookup chain (proposed): FreeDV Reporter grid (free) → callook.info (US only, free, no key, FCC data; grid geocoded from mailing address, not exact) → HamQTH (worldwide, free account per user, asks for "Data provided by HamQTH.com") → QRZ (optional; full data needs user's XML subscription, $35.95/yr). Logins in iOS Keychain. Cache results. Show name + city only, never street address. Offline: country from callsign prefix only.
  - Flags: built from the ISO country code as emoji (no image assets, no license). DXCC entities without an ISO flag (Market Reef, Sable Island, etc.) → code + globe icon. Flags on COMMS, Callsign sheet, Map station card, Log rows (Sal: "YES!!!").
  - Station > Display: Units IMPERIAL / METRIC (Sal asked). Station > "Callsign lookup (when online)" toggle + sources.
  - Map card Last TX now formatted (12:27 PM), per the Local/UTC setting.
- To check before coding lookup: cty.dat (country-files.com) license for the offline prefix table; ADIF MODE/SUBMODE for RADE; VHF/UHF list vs ARRL band plan.
- Open question to Sal: HamQTH setup in onboarding or only under Station > Sources?
- Waterfall stutter (Sal 2026-11-25): rows are made every 64 ms (512-pt FFT at 8 kHz), but LiveRxView rebuilds the waterfall image only in its 250 ms refresh loop, so it jumps ~4 rows at a time. Proposed fix: separate ~20 fps waterfall redraw (only when a new row exists). Cost is tiny (192×160 image). Awaiting Sal's OK.

## Rewrite 20: Sal chose DIRECTION A ("Field Radio"); v2 mockups published 2026-11-25
- Sal's asks (all mocked up in canvas row "Direction A v2", same artifact link as below):
  1. Receive page renamed COMMS with a big PTT "HOLD TO TALK" button (wired in Phase 2). Last heard card gets a quick LOG button.
  2. Frequency tile opens a quick-reference sheet: HF FreeDV calling frequencies (tap to set) + VHF/UHF US calling frequencies (6 m 50.125 / FM 52.525; 2 m 144.200 / FM 146.520; 70 cm 432.100 / FM 446.000) + a band-edges tab. Note: LSB below 10 MHz, USB above.
  3. LOG tab (like SkipJS8): Contacts (QSO) vs Heard (auto) toggle; stats (contacts, heard, best DX); day-grouped list. EXPORT screen: ADIF or CSV; range last day / week / month / year / all time; "include heard (SWL)" toggle; EMAIL button + Share/Save to Files.
  4. STATION > Display: time shown as LOCAL or UTC (applies to Map, Last heard, Log; exports always UTC) + MI/KM. Fixes the raw ISO "Last TX" string on the Map card.
- Nav is now 4 tabs: COMMS, MAP, LOG, STATION (Tests moves under Station > Diagnostics).
- To verify before coding: ADIF MODE/SUBMODE for RADE (mockup shows DIGITALVOICE/RADE as a placeholder); VHF/UHF frequency list against the ARRL band plan.
- NEXT: Sal reviews the A v2 row and comments; then (with his OK) code D in small steps.

## UI MOCKUPS 2026-11-25 ~14:40 (before coding D)
- Sal asked for mockups first. Claude Design canvas "SkipZone Comms UI Mockups": https://claude.ai/artifact/3WVYFR5XQfwt4CSaMm4U1X (private to Sal). Source files: Cowork outputs folder skipzone-mockups/project/ (temporary; canvas is the durable copy).
- Two directions × four screens (390×844): A "Field Radio" (dark, tactical, amber readouts, Barlow Condensed + JetBrains Mono, Maidenhead grid on the map) and B "Clean" (Apple-style light cards, Inter, blue accent). Screens: Receive, Map, Station, First run (step 3 of 5: Connect your radio).
- Mockup assumptions to confirm with Sal: 3 tabs (Receive, Map, Station; Tests moves to Station > Diagnostics); Last heard is the hero card; frequency + headphones as two tiles; Stop/Start as a big full-width button; Details and Audio/Sound collapsed by default; onboarding = 5 steps (welcome, callsign/grid, radio, headphones, first listen).
- NEXT: Sal picks a direction (or a mix) and comments on nuances; then code D to match.

## Fixes VERIFIED 2026-11-25 ~14:25: Done button works; red me→transmitter lines gone. No shots seen (quiet band; shots only fire on named rx_reports, i.e. after a decoded End of Over).
- D (UI pass) design proposed, awaiting OK: (1) Live RX: frequency + band/calling-frequency quick picker on the main page (synced with Station tab + Reporter freq_change); (2) headphones row shows the actual connected output (icon + name + "connected", warning if it's the radio); (3) presets as a drop-down menu; (4) tuning warning wording "Tuning looks off (receiver reads N Hz)"; (5) Hang Risk cleanup: AVAudioSession calls on one serial audio queue; (6) Live RX layout: status pill + Last heard up top, waterfall, then collapsible "Details" and "Audio" sections; (7) Station tab note: don't report from FreeDV and SkipZone Comms under the same callsign at once.

## Rewrite 19: two fixes WRITTEN (Sal OK'd "Yes"; not yet built)
- StationView: @FocusState on the frequency field + keyboard toolbar "Done" (also sends resignFirstResponder so it closes the keyboard for any field) + .scrollDismissesKeyboard(.interactively). Backup StationView-20261125.swift.
- MapView: removed red me→transmitter MapPolylines (left a REMOVED comment). Backup MapView-20261125b.swift.
- Still waiting for the rest of Sal's cut-off sentence about "something that indicates a signal went...".
- Current tab set: Live RX, Tests, Map, Station. Remaining plan: D UI pass (frequency on Live RX, presets drop-down, clear headphones display, tuning wording, Hang Risk cleanup, help note: don't report from FreeDV and SkipZone Comms with the same call at once) → E Phase 2 (TX) planning.
- Commits pending confirmation: C2, C3, game mode.

## Game mode BUILT 2026-11-25 14:11: works (Sal sees sonar rings and shot animation; 56 stations, 1 transmitting).
- BUG 1 (Sal): Station tab frequency field uses the decimal pad, which has no Done/return → keyboard can't be dismissed. Proposed fix: @FocusState + keyboard toolbar "Done" button (+ .scrollDismissesKeyboard(.interactively) on the Form).
- BUG 2 (Sal): red line from ME to the transmitting station (e.g. VK3KQT) reads as "W6SAL is transmitting to them", which is wrong. Proposed fix: remove the red me→transmitter lines; transmitting is shown by wobble + ripple, and cyan shots show who actually heard whom.
- Both proposed, awaiting Sal's OK. Sal's message was cut off ("something that indicates a signal went...").

## Map GAME MODE WRITTEN 2026-11-25 (Sal: "yeah buddy"; not yet built)
- MapEffects.swift (new): shot timing (flight 0.6 s, hit 1.0 s, fade from 2 s, gone at 3 s), greatCirclePoint/greatCirclePath (geodesic interpolation), StationPin view (transmitting = phaseAnimator wobble ±10° + outgoing ripple; hit = pop scale up to 1.6x in 0.3 s + cyan sonar ring + "+N dB" label rising/fading).
- StationMap.swift: MapShot {id, fromCallsign, toSid (nil = me), toCallsign, snr, start}; mapShots Mutex; queueMapShot (dedupe same from+to within 2 s, keep 20, expire 3 s); readMapShots; rx_report with non-empty callsign (and sender != receiver) queues a shot to that receiver.
- LiveRx.swift: our own EOO decode queues a shot to me (toCallsign = Station tab callsign).
- MapView.swift: pins → StationPin with latestHit(); cyan shot polylines (sender → receiver, growing); our own Reporter row hidden (blue "me" pin instead); loop ~30 fps while shots exist, 4 fps otherwise, station data 1 Hz. Existing red me→transmitter lines kept.
- Backups: MapView-20261125.swift, StationMap-20261125.swift, LiveRx-20261125d.swift.

## C3 VERIFIED 2026-11-25: builds, map fills with stations, red lines work. Sal: "YES that is awesome."
- Sal request: video-game style animation: sender shakes → line shoots out → hits receiver → receiver sonar ring / quick bounce.
- Claude design proposed (awaiting OK): today's red line is ME → transmitting station; true sender→receiver comes from rx_report (receiver sid heard callsign X at SNR) → "shot" events queue (Mutex, last ~20, expire ~3 s; skip empty-callsign reports); transmitting stations wobble (+ outgoing ripple) while tx; shot = geodesic line (MapPolyline contourStyle .geodesic) growing from sender to receiver over ~0.6 s via a ~30 fps loop only while shots are active, then receiver hit = keyframe bounce (scale 1→1.6→1) + expanding fading sonar ring + brief SNR label; our own decodes ("Last heard") shoot from that station to ME. Optional later: sound effect toggle.

## Rewrite 18: feature C3 (Map tab) WRITTEN, not yet built
- StationMap.swift: ReporterStation struct + reporterStations Mutex table keyed by sid; applyReporterEventJSON(body) handles bulk_update and single events (new_connection, remove_connection, freq_change, tx_report, rx_report (sid = receiver), message_update); callsign→grid memory in UserDefaults "callsignGridCache" (rememberGrid/rememberedGrid, cap 5000); hamBands list + bandName(for:).
- Reporter.swift: clears table on Engine.IO open and on stop; every "42" event → applyReporterEventJSON. Backup Reporter-20261125.swift.
- Maidenhead.swift: gridCenter(grid) (4/6, or first 6/4 of longer grids). Backup Maidenhead-20261125.swift.
- MapView.swift (new "Map" tab, 4th of 5): Apple Maps; blue = me (Station grid), orange = stations, red = transmitting (+ red line from me), gray "(last known)" = last decoded callsign not on the live list, placed from memory; band menu (All/160…10 m) + "Same freq as me" (±3 kHz of Station tab frequency); status line; tap pin → card (freq/band, TX state or last TX, heard X at N dB, message, software version, distance mi/km).
- ContentView: tabs Live RX, Tests, Map, Station. Backup ContentView-20261125b.swift.
- Commit status: C2 commit asked, unconfirmed.

## C2 VERIFIED LIVE 2026-11-25 13:55
- Bench test (FreeDV/FT-891 → QMX → iPhone): Live RX showed "Last heard: W6SAL · SNR 19.7 dB · 13:55" after XMIT release; EOO frames 1; sync 71.1%. Waterfall showed the over as a saturated red block, band noise after.
- Reporter check 13:57: only ONE W6SAL row visible: version "FreeDV 2.4.1", 14.2450, CM97bg, Last TX 1:55:27 PM, RX callsign "--" → that's the Mac FreeDV (its Reporting is still on), not SkipZone Comms. Our app's row ("SkipZone Comms 0.1") not visible. Unknown whether the server shows two connections with the same callsign or our reporter dropped. Next: turn off Reporting in Mac FreeDV, check the iPhone Station tab status, transmit again, look for the SkipZone Comms row with RX callsign W6SAL.
- NEXT: commit C2, then propose C3 (station map).
- 13:59 with Mac FreeDV reporting OFF: Reporter shows our row: W6SAL, CM97bg, "SkipZone Comms 0.1", 14.2360 MHz (app's frequency field, still the default; radio was on 14.245), "Receive Only", message "SkipZone Comms (iPhone)", TX N/A, RX callsign "--", RX mode RADEV1, SNR 20. → C1 rx_report works. The server apparently shows ONE row per callsign: don't run FreeDV and SkipZone Comms reporting under the same call at once. RX callsign "--" likely because the 10 s empty-callsign reports follow the named one (FreeDV behaves the same; unverified).
- C3 design proposed (awaiting OK). Server event fields (from freedv-backend FreeDVReporter.cpp handlers): new_connection {sid,last_update,callsign,grid_square,version,rx_only,connect_time}; remove_connection {sid,...}; tx_report {sid,last_update,callsign,grid_square,last_tx,mode,transmitting}; rx_report {sid,last_update,receiver_callsign,receiver_grid_square,callsign,snr,mode}; freq_change {sid,last_update,callsign,grid_square,freq}; message_update {sid,last_update,message}; bulk_update = array of [eventName, args] (replay on connect).

## Rewrite 17 summary
- Screenshot confirms C2 stream test: "Callsigns: VK5KVA, VK3TPM"; all other numbers unchanged (sync 92.4%, SNR 28.3 dB, 2 EOO / 180 bits, 55.0 s speech, 0 dropped, 0.283 ms per 20 ms chunk, 70.7x). Callsign decode adds no measurable cost.
- Tabs now: Live RX, Tests, Station.
- Order remaining: commit C2 → live bench test "Last heard: W6SAL" → C3 station map → D UI pass (frequency on Live RX, presets drop-down, clear headphones display, tuning wording, Hang Risk cleanup) → E Phase 2 (TX) planning incl. Reporter "Transmitting".

## C2 VERIFIED OFFLINE 2026-11-25 ~13:55
- build-ios.sh: clean (3 CXX lines, no errors, Done). App built.
- Tests tab stream test decoded the 2 End of Over callsigns in offair_8k.wav: **VK5KVA, VK3TPM** (VK3TPM = Peter Marks, who gave the PLT blessing). First callsigns ever decoded by SkipZone Comms; rade_text (BSD) works on iPhone.
- Worth telling Peter in the results email: the app decoded his own callsign from rade_c's FDV_offair.wav.
- NEXT: commit; bench test (FreeDV with W6SAL callsign → Live RX "Last heard: W6SAL"; Reporter RX report with callsign); then C3 (station map).

## Rewrite 16: feature C2 (callsign decode) WRITTEN, not yet built
- Copied unmodified BSD files from vendor/freedv-backend (commit 49006b0, 2026-11-12) to Spikes/ios-build/helpers/freedv_backend/: rade_text.cpp/.h, ldpc_encode.cpp/.h, ldpc_decode.cpp/.h, HRA_56_56.h + LICENSE-freedv-backend + README.md (provenance, credit Mooneer Salem in Acknowledgements).
- helpers/util/logging/ulog.h: our no-op stand-in for microlog macros (rade_text.cpp includes "../util/logging/ulog.h").
- helpers/szc_callsign.c/.h: szc_decode_callsign(eoo_bits, n_bits, out, cap) → length or 0; calls rade_text_rx(rt, bits, n_bits/2) like FreeDV's RADEReceiveStep.cpp. Not thread-safe (rade_text static state).
- build-ios.sh (backup Spikes/backup/build-ios-20261125.sh): ADDED loop compiling helpers/freedv_backend/*.cpp with clang++ -std=c++20 -O2 -DNDEBUG, -I helpers.
- project.xcproj: OTHER_LDFLAGS[sdk=iphoneos*] += -lc++.
- Bridging header: + szc_callsign.h.
- LiveRx.swift: LiveStatus + lastCallsign/lastCallsignSnrDb/lastCallsignTime; decodeLastCallsign(rx) helper; on EOO decode → status + reporterSendReceive(callsign, snr).
- LiveRxView: "Last heard: CALL · SNR x dB · time" (blue, bold) under EOO count.
- StreamTest/DecodeTestView: stream test decodes callsigns at each EOO in offair_8k.wav and shows "Callsigns: ...".
- Backups: LiveRx-20261125c, LiveRxView-20261125f, StreamTest-20261125, DecodeTestView-20261125, Bridging-Header-20261125.
- Test plan: (1) rerun build-ios.sh (look for CXX lines, no errors); (2) Cmd+R; (3) Tests tab → Stream test → Callsigns line (offline, 2 EOO frames in the clip); (4) bench over from FreeDV with W6SAL as its callsign → Live RX "Last heard: W6SAL"; Reporter shows the RX report.
- Pending commits: C1 commit asked; C2 after test.

## C1 VERIFIED 2026-11-25: built, GPS grid works, Reporter shows Connected (so wss:// TLS to qso.freedv.org WORKS; no ATS exception needed). Sal: "it works great".
- UI backlog (D) add: move Radio Frequency onto the main Live RX page (Sal).
- C2 plan proposed (awaiting OK): copy freedv-backend BSD files (rade_text.cpp/.h, ldpc_encode/decode.cpp/.h, HRA_56_56.h) into Spikes/ios-build/helpers/freedv_backend/ (vendor/ untouched), our own no-op ulog.h stub at helpers/util/logging/ulog.h (rade_text includes "../util/logging/ulog.h"); build-ios.sh add-only loop compiling helpers/freedv_backend/*.cpp with clang++ -std=c++17; C wrapper szc_callsign.c/.h: szc_decode_callsign(eoo_bits, n_bits, out, cap) (FreeDV calls rade_text_rx(text, eooOut, rade_n_eoo_bits/2), i.e. symSize = bits/2); app links -lc++; on EOO in processLiveChunk decode → liveStatus lastCallsign + rx_report with callsign; Live RX shows "Last heard: CALL (SNR, time)"; StreamTest also decodes the 2 EOO frames in offair_8k.wav (offline test).

## Feature C1 + GPS grid WRITTEN 2026-11-25 (Sal OK'd; not yet built)
- Reporter.swift: own Socket.IO/Engine.IO v4 framing over URLSessionWebSocketTask (no 3rd-party lib, no classes); wss://qso.freedv.org/socket.io/?EIO=4&transport=websocket (hypothesis: TLS works; FreeDV uses ws:80); auth role "report", callsign, grid_square, version "SkipZone Comms 0.1", rx_only true, os "iOS x", protocol_version 2; on "connection_successful" sends freq_change/tx_report/message_update; reconnect every 10 s; outbox AsyncStream drained by one sender; Mutex globals reporterShared/reporterRun/reporterSocket. API: reporterStart/Stop, reporterSetFrequency(hz:), reporterSetMessage, reporterSetTransmitting (Phase 2), reporterSendReceive(callsign:snr:).
- Maidenhead.swift: maidenheadGrid(lat,lon,characters 4/6), isValidGrid, normalizedGrid, currentGridFromGPS (iOS 18 CLServiceSession + CLLocationUpdate.liveUpdates, no delegate; only the grid is kept).
- StationView.swift (new "Station" tab): callsign, grid (typed or "Use GPS for my grid", 4/6 picker), dial frequency MHz (default 14.236), status message (default "SkipZone Comms (iPhone)"), "Report to qso.freedv.org" toggle (disabled until callsign + valid grid), status line. reporterConfigFromSettings(), startReporterIfEnabled().
- ContentView: third tab Station; onAppear resumes reporting if it was on.
- LiveRxView: rx_report (callsign "") every 10 s while in sync.
- project.xcproj: added INFOPLIST_KEY_NSLocationWhenInUseUsageDescription.
- Backups: project-20261125.xcproj.bak, ContentView-20261125.swift, LiveRxView-20261125e.swift.
- Test plan: Station tab → callsign W6SAL, Use GPS (expect CM97xx), freq 14.245, toggle on → status Connected; check qso.freedv.org lists W6SAL with SkipZone Comms version; then bench-test over → RX report appears.

## freedv-backend findings (cloned 2026-11-25 to vendor/freedv-backend, --depth 1)
- LICENSE: BSD 2-Clause, (c) 2026 Mooneer Salem.
- src/pipeline/rade_text.cpp/.h (EOO callsign text with FEC), ldpc_encode/decode.cpp, HRA_56_56.h: BSD (Mooneer Salem). Logging via util/logging/ulog.h: MIT (Andrei Gramakov). → The EOO callsign decoder is BSD. ANSWERS the long-open EOO/LGPL question (Lee's copy was LGPL; this upstream one is BSD). API: rade_text_create/destroy, rade_text_generate_tx_string(str → float syms), rade_text_set_rx_callback(on_text_rx_t), rade_text_rx(syms, symSize). Uses CRC + LDPC HRA_56_56.
- src/util/SocketIoClient.cpp header says GNU (L)GPL 2.1 → do NOT copy; write our own Socket.IO framing.
- src/reporting/FreeDVReporter.cpp (BSD) protocol, as read:
  - URL: ws://qso.freedv.org:80/socket.io/?EIO=4&transport=websocket (TLS 443 only when built with ENABLE_TLS_SUPPORT). iOS ATS prefers wss:// (hypothesis: server supports wss since the web UI is https; test).
  - Engine.IO/Socket.IO frames: server "0{pingInterval,pingTimeout}" open; client "40{auth}" namespace connect; events "42[name, data]"; ping "2" → pong "3".
  - auth: role "report" (or "report_wo"/"view"), callsign, grid_square, version, rx_only (bool), os, protocol_version 2. Valid only if callsign and grid set.
  - After "connection_successful": send freq_change {freq: Hz (uint)}, tx_report {mode, transmitting: bool}, message_update {message}.
  - rx_report {callsign, mode, snr (int)}.
  - Server events: new_connection, connection_successful, remove_connection, tx_report, rx_report, freq_change, message_update, qsy_request, bulk_update (→ station list/map data with grids).
  - Also hide_self / show_self.

## Rewrite 15 summary (2026-11-25 ~12:15)
- Feature B (waterfall) BUILT and WORKS after the FFT fix: RADE block ~0.75-2.3 kHz centered on the 1.5 kHz marker; QMX filter edges ~0.25-2.6 kHz visible; SNR 19.8 dB, offset -9 Hz, first EOO frame counted (FreeDV likely sent W6SAL; bits saved by szc_rx_last_eoo_bits).
- Sal committed (waterfall/tuning warning/presets) and cloned freedv-gui (--depth 1) into vendor/freedv-gui.
- Finding: freedv-gui's reporter code is NOT in that repo; it's in freedv/freedv-backend (fetched by cmake/BuildFreeDVBackend.cmake). freedv-gui COPYING header: "Radio integrations and code common to both the FreeDV application and the integrations are licensed under the BSD license" (freedv-gui itself LGPL-2.1). Verify freedv-backend's LICENSE when cloned.
- Web (freedv-backend PR #84): protocol doc docs/reporting-protocol.md in freedv-backend; Socket.IO v4 / Engine.IO 4 to qso.freedv.org, single namespace, text frames, no acks; client events freq_change (+ optional sideband USB/LSB), tx_report, rx_report (sent per decoded EOO callsign, plus empty-callsign report every 10 s while in sync), message_update ({message}); server also has qsy_request. RADEV2 uses a separate test server.
- Big side benefit to check: freedv-backend may contain the EOO callsign (rade_text) encode/decode under BSD, which would answer the long-open EOO-format/LGPL question.
- NEXT: Sal clones freedv/freedv-backend into vendor/; Claude reads LICENSE, docs/reporting-protocol.md, FreeDVReporter.cpp, and any rade_text code; then proposes feature C design (RX reports now, TX-ready, station map from grids).

## Rewrite 14 summary (2026-11-25 ~12:00)
- Feature A (tuning warning) BUILT and WORKS (Sal: "It works well"). Test: QMX 100 Hz off → warning showed "off by about -34 Hz" (receiver's offset reading wraps for large errors, so the number isn't the true error; the warning still trips).
- UI pass (D) backlog, from Sal:
  1. Presets as a drop-down (Picker, .menu).
  2. Headphones section: show clearly WHICH output is connected (e.g. headphone icon + "Bose NC 700 Headphones, connected"), not just "Choose headphones / Speech will play here"; the small route line at the top isn't clear enough.
  3. Tuning warning wording: "Tuning looks off (receiver reads N Hz)" instead of "off by about N Hz" (Claude's suggestion; Sal didn't object; do in D).
- Xcode "Failed to open MyApp.swift / no such file" popup: editor glitch after files were rewritten outside Xcode (+ iCloud); file is intact; click refresh or reopen from the navigator.
- Xcode showed 2 yellow warnings + 1 purple runtime warning (contents not yet reported; suspect "Hang risk" from audio session calls on the main thread).
- Feature B (waterfall) WRITTEN 2026-11-25 (Sal: "make it happen"; not yet built): new Waterfall.swift (512-pt FFT via Accelerate vDSP.DiscreteFourierTransform, Hann window, 192 bins = 0-3 kHz at 15.6 Hz, 160 rows ≈ 10 s, Mutex ring buffer; makeWaterfallImage() auto-scales to mean level, FreeDV colors black→blue→green→red; WaterfallView 150 pt with 1.5 kHz red marker and 0-3.0k labels). LiveRx.processLiveChunk calls waterfallPush(p8, n8) on the 8 kHz post-trim audio; resetLiveState resets it. LiveRxView shows WaterfallView above the status card, refreshes image 4x/s, imports CoreGraphics. Backups: backup/LiveRx-20261125b.swift, LiveRxView-20261125d.swift.
- First B build FAILED (Waterfall.swift: "Generic parameter 'V' could not be inferred", "Missing arguments for parameters 'outputReal', 'outputImaginary'"): this SDK's vDSP.DiscreteFourierTransform.transform takes inout output arrays. Fixed 2026-11-25 (marked FIX). Rebuild pending.
- Purple runtime warnings CONFIRMED: "AVAudioSession Hang Risk" (5 items: setActive/category calls on the main thread; Apple suggests the async activate API). From prepareSessionForPicker/configureLiveRxSession/playSpeech. Not urgent; fix later by moving session calls to one serial audio queue (JS8 lesson) or the async API. Add to D/cleanup.
- NEXT after B tested: C (FreeDV Reporter: RX now, TX-ready; map of operators from Reporter grids).
Phase: 1 (Receive): core exit MET. On-air sync 2026-11-24; two-radio bench test PASSED 2026-11-25. Audio controls + presets BUILT and WORKING (Sal confirmed). Next: commit, then choose the next Phase 1 feature.
Prompts since last update: 0 of 4

## 2026-11-25: Sal chose to do ALL of A through E, in order
- A (tuning warning) WRITTEN, not yet built: LiveRxView counts 250 ms ticks where sync && |freq offset| > 30 Hz; after 8 ticks (2 s) shows orange "Check tuning: off by about N Hz" + explanation in the status card; clears when in sync with small offset; holds verdict while unsynced; resets on Start. Backup: backup/LiveRxView-20261125c.swift. Threshold basis: matched radios read 0.2 Hz; the 700 Hz mismatch read -58.8 Hz (FreeDV manual: 700D needs ±60 Hz). Heuristic; tune if it false-alarms on real stations.
- Next: B waterfall → C FreeDV Reporter (RX) → D UI pass (presets drop-down, layout) → E Phase 2 TX planning. Each needs Sal's OK on its design before code.
- IDEA (Sal, 2026-11-25): map of operators, especially who's transmitting now. Online: FreeDV Reporter already gives each station's grid locator + TX status → plot with MapKit (Maidenhead → lat/lon); fold into C. Offline (no internet): RADE V1 only carries End-of-Over bits (180 soft bits seen in our test), believed to hold the CALLSIGN only (format unconfirmed; rade_text/LGPL question open) → no location in-band. RADE V2 has a ~25 bit/s aux data channel (RadeAPIUse.md; "text encoding is the caller's responsibility") that could in principle carry callsign + grid, but only if FreeDV defines a common format. Offline fallback idea: cache callsign→grid from Reporter while online. Questions for David/Peter: EOO text spec (callsign only? grid?), V2 aux-channel plans.
- NEW REQUIREMENT (Sal, 2026-11-25): on the TX side, report to FreeDV Reporter (https://qso.freedv.org/#/) so W6SAL shows as "Transmitting" with frequency/mode, like FreeDV does. Design C so the same Reporter client handles RX reports now and TX status later. Check the Reporter protocol (Socket.IO) and the Swift client library license before coding.

## Status at rewrite 13
- DONE 2026-11-25: input trim, speech volume, 3-band EQ, level color, presets (Sal: "Sliders work", "Preset filters work great").
- PENDING: commit (milestone + audio controls + presets). Suggested message: "Phase 1: live RX verified; audio trim, speech EQ, presets, keep-awake".
- Keep-screen-awake: built with these changes; Sal hasn't explicitly confirmed the lock behavior yet.
- Candidate next features (Sal to pick): (a) tuning warning (high SNR + slipping sync → "check frequency, both radios must match"); (b) waterfall/spectrum on Live RX; (c) FreeDV Reporter RX reporting (Socket.IO client, qso.freedv.org; check library license); (d) UI pass (presets as drop-down, screen layout); (e) start Phase 2 (TX) planning: QMX SSB Input = USB, VOX vs CAT PTT in SSB mode, TX level/ALC.

## 2026-11-25 ~11:00: audio controls WRITTEN (Sal OK'd "Lets go"; not yet built/tested)
- LiveRx.swift: inputTrimLinear Mutex + setInputTrim(db:); processLiveChunk applies trim (clamped ±1.0) before level meter and resampler; AVAudioUnitEQ (3 bands: low shelf 250 Hz, parametric 1.5 kHz / 1.5 oct, high shelf 3.5 kHz) inserted player → EQ → mixer; LiveRx struct gains `eq`; makeSpeechEQ(), applySpeechAudio(live, bass, mid, treble, volume) (volume = eq.globalGain, so player.volume stays the safety mute).
- LiveRxView.swift: @AppStorage settings (inputTrimDb -12..+24, speechVolumeDb 0..18, eqBass/Mid/TrebleDb -12..+12), "Audio" card with sliders + "Reset audio to flat"; onChange applies live; settings re-applied after Start; input level line colored (red > -6 dBFS "too hot", orange < -70 dBFS "very quiet").
- Backups: SkipZoneComms/backup/LiveRx-20261125.swift, LiveRxView-20261125.swift.
- Sal confirmed 2026-11-25: audio controls build, sliders work, sounds good.
- Presets WRITTEN 2026-11-25 (Sal OK'd; not yet built): new AudioPresets.swift (AudioPreset struct, audioPresets list, matchingPreset()); LiveRxView presetPicker row of buttons at top of the Audio card ("Preset: <name>" or "Custom" when sliders don't match), applyPreset() sets bass/mid/treble/volume (not Radio input). Presets (bass/mid/treble/vol dB): Flat 0/0/0/0; Voice Booster -3/+4/+3/+6; Clarity -6/+3/+6/+6; Warm +4/0/-2/+3; Easy Listening +2/-2/-4/0; Loud & Clear -4/+6/+4/+12. Values are starting guesses, tune by ear. Backup: backup/LiveRxView-20261125b.swift.
- Not built: tuning warning (high SNR but slipping sync → "check frequency"); proposed, awaiting OK.
- Sal 2026-11-25: FreeDV "Start Modem" flips the FT-891 from SSB (USB) to DATA every time → echoey/garbled audio (DATA mode OTHER SHIFT/filters move the signal). Fix: FreeDV Tools → Options → Rig Control → "No frequency or mode changes" (+ "Use USB/LSB instead of DIGU/DIGL"). Added to docs/Phase1-Bench-Test-FT891-to-QMX.md section E.
- Sal UI note: presets would be nicer as a DROP-DOWN (Picker, .menu style). Deferred to the UI pass (UI not designed yet).
- Commit of the bench-test milestone requested; not yet confirmed.

## MILESTONE 2026-11-25 ~10:45 PST: BENCH TEST PASSED (two radios)
FreeDV 2.4.1 (Mac, Yeti mic) → Digirig → FT-891 (USB, 5 W, dummy load, CAT via Hamlib FT-891 38400) → leakage → QMX (USB, 14.245.00, short wire) → iPhone SkipZone Comms Live RX → Bose. Sal: "It worked between two radios. It sounds good enough to make out."
- First try at 14.245: SYNC, SNR 17 dB, but speech garbled; cause: FT-891 VFO A was at 14.244.30 (700 Hz off; Hamlib/DATA settings moved it; VFO B showed D-L 14.245.700). Large offsets make RADE lock onto shifted carriers → good SNR, unintelligible speech (displayed offset -58.8 Hz was misleading). Fix: both radios exactly 14.245.000 USB, FreeDV Rig Control "No frequency or mode changes".
- Earlier at 7.177 with no wire on the QMX: input -75.5 dBFS, sync 1.4%, robotic audio (too weak).
- Sal's feature ideas (not built, awaiting OK): (1) speech EQ (bass/mid/treble) on decoded audio; (2) radio input "sensitivity" slider. Claude's view: both small; EQ via AVAudioUnitEQ between player and mixer plus a speech volume; input as a gain TRIM (dB) with a target-zone meter, noting gain can't improve SNR (RADE decodes on SNR), it only fixes too-quiet/too-hot radio audio. Also worth considering: a "tuning" warning when SNR is high but speech is garbled (frequency mismatch).

## 2026-11-25 morning
- Sal connected the FT-891 to the Digirig and shared his "FT-891 Digital Modes Setup Guide" (FT8/JS8: DATA mode, OTHER DISP/SHIFT 1500, DATA IN REAR, CAT 38400, CAT PTT, HF PWR 30).
- Claude wrote docs/Phase1-Bench-Test-FT891-to-QMX.md: FreeDV (Mac, RADEV1, Yeti mic) → Digirig → FT-891 in plain USB with 11-05 SSB MIC SELECT = REAR, 16-01 HF SSB PWR = 5, into a dummy load → QMX (USB, same freq, no antenna) → iPhone Live RX → Bose. FreeDV: Hamlib Yaesu FT-891, 38400, PTT CAT, "Use USB/LSB instead of DIGU/DIGL", Reporting off, TX Attenuation start -10 dB, ALC just nudged. Frequency: clear spot in 20 m General phone segment, e.g. 14.245 USB. Revert list included (11-05 back to MIC, 16-01 back).
- Why SSB not DATA on the FT-891: DATA mode's OTHER DISP 1500 offsets the displayed frequency; both radios must show the same carrier frequency.
- Keep-screen-awake code written last night, not yet built/tested.

## MILESTONE 2026-11-24 20:22 PST
SkipZone Comms Live RX on iPhone 16 Pro Max, QMX over USB-C, 7.1815 MHz LSB (US RADE net), antenna connected:
SYNC green, SNR -2.1 dB, freq offset 0.2 Hz, sync 54.2% of symbols, 3.7 s speech decoded of 7.1 s received, input -46.5 dBFS, 0 EOO yet.
Output was still the QMX (no headphones picked), so speech was correctly MUTED by the safety check ("Pick your AirPods..."). Next: pick the Bose and listen.
Same evening, official FreeDV 2.4.1 on the Mac with the same QMX also synced (SNR 4 dB) and Sal heard voices.
Root cause of earlier silence: QMX stuck state; fixed by power-cycling the QMX and replugging USB (not propagation, not our code).

## Update Rule (read first)
- Claude reads this file FIRST at the start of every chat.
- Claude counts Sal's prompts. After every 4th prompt, Claude rewrites this whole file (never a partial diff), resets the counter to 0, and says "handoff.md updated" in one line.
- Also update on "wrap up" or at the natural end of a session, even if the count is under 4.
- Each rewrite bumps the Date. Bump the Session number only when a new chat starts.
- Move finished items to "Done" with the date. If something looks stale or contradictory, flag it under Open Questions; do not guess.
- This file wins over other notes unless Sal says otherwise.

## Where We Stopped (pick up here) [UPDATED rewrite 20]
- RX, waterfall, Reporter (C1), callsign decode (C2), map + game mode (C3) all built and verified on device.
- D (UI pass): Direction A chosen; A v2 mockups published; waiting on Sal's comments before any UI code.
- E (Phase 2 TX planning) follows D.
- Commits for C2, C3, game mode and the two fixes are NOT confirmed yet (last confirmed: b359ba9).
- The 2026-11-24 notes below are history (the QMX stuck state was fixed by power-cycling + replugging USB).

## Where We Stopped on 2026-11-24 (history)
- Live RX on the iPhone works end to end (route, safety, 48 kHz 2 ch) but never synced on air tonight (7.1815 LSB net, then 20 m).
- A/B check started: QMX plugged into the Mac running official FreeDV 2.4.1 (RADEV1, No PTT/CAT, playback External Headphones, mic Yeti, reporting W6SAL/CM97bg suggested). FreeDV ALSO shows no sync, a mostly BLACK waterfall (a few broadband streaks in the first ~17 s, then dark) and a near-empty Level meter → FreeDV is getting little/no audio from the QMX.
- Ruled out by Sal's tests: QMX mode (LSB ↔ Digi: no change); AGC Threshold S 8 → 0 (no change; Claude asked Sal to restore 8).
- Odd: turning QMX VOX OFF made the FreeDV waterfall disappear completely (hypothesis: QMX menu changes briefly reset its USB audio and FreeDV lost the stream).
- After Stop/Start Modem + Switch to Analog (FreeDV freq box 7.0830): waterfall still black with short broadband streaks every few seconds spanning ~150 Hz-2.7 kHz (clicks/static crashes through the SSB filter), Level meter near empty. Antenna IS connected. Sal now hears NO audio at all in Analog ("not getting any audio out of my speakers now").
- Conclusion so far: the problem is the QMX → computer audio path (or QMX state), not SkipZone Comms. Sal pivoted: "How do I get more audio out of the radio?"
- Web search could NOT confirm a QMX menu setting for USB receive audio level (groups.io thread "QMX no / very low receive audio in WSJT-X" exists; fix not readable here). Forum notes: QMX audio devices can come up muted on a computer; power the QMX on first, then reconnect USB.
- NEXT (step 1 given): reset to known good: power-cycle the QMX, then unplug/replug USB, restart FreeDV (Tools > Audio Config if devices changed), Analog mode, listen for band hiss.
- Known-good baseline to compare: QMX + iPhone + iFTx (FT8 on 7.074, Digi mode) worked before; our app read -51.8 dBFS band noise at 19:02.
- Reporter at ~20:10: active PNW RADE net on 160 m (1.870; AB7LK, W4XA, WB7BHN, K7YAY, KG7ZA, SNR 6-17) — QMX (not QMX+) likely lacks 160 m; Japanese stations on 7.167.
- Option 2 (FreeDV + FT-891/Digirig into a dummy load → QMX + iPhone) still planned for tomorrow.
- Commits: b359ba9 confirmed. Phase 1 step 2 commit unconfirmed. Step 3 uncommitted (WIP commit suggested).

## Current Goal
Lock the Direction A v2 UI with Sal (COMMS + PTT, frequency reference, log + ADIF/CSV export, Local/UTC), then code D to match.

## QMX + FreeDV settings (FreeDV "Getting Started – QMX" page, uploaded 2026-11-24)
- Use USB/LSB by band convention; NOT Digi mode (Digi = FSK only).
- Audio and CAT over USB; ports come up named correctly. Mac: QMX CAT likely /dev/tty.usbmodem1101; /dev/tty.usbserial-211420 likely the Digirig's CP2102 (Serial PTT, Use RTS = Digirig settings for the FT-891).
- Hamlib CAT: Rig Model "QRPLabs QMX", serial rate MUST be set (115200 shown) even though it's virtual; PTT uses CAT.
- Tools → Options → Rig Control: check "Use USB/LSB instead of DIGU/DIGL", or the QMX switches to Digi on transmit.
- QMX transmit audio source for SSB must be USB, not Mic: QMX Menu > SSB > Input = USB. (Key for Phase 2 TX from the iPhone.)
- QMX applies AGC and EQ to TX audio by default; turning off may help but reportedly not required.
- FreeDV TX Attenuation works on the QMX (-3 dB ≈ half power).
- Weak/no waterfall fix: set the QMX AGC threshold to 0.

## QRP Labs QMX mini: DEFAULT AGC settings (Sal's radio, read 2026-11-24, before any change)
| Setting | Default value |
| --- | --- |
| AGC | On |
| Threshold S | 8 |
| Slope dB per dB | 80 |
| Noise filter | 10 |
| Hang time | 80 |
| Smooth samples | 50 |
| Recovery dB/s | 10 |
| Sample blocks | 2 |
| S9 sounds like S9 | (listed by Sal; value as shown on the radio) |
| AGC Display | On |
| AGC dB per bar | 3 |
Restore these values if a change makes things worse.

## Settings to change for FreeDV / SkipZone Comms (2026-11-24)
| Where | Setting | Default / now | Change to | When | Why / source |
| --- | --- | --- | --- | --- | --- |
| QMX AGC | Threshold S | 8 | 0 | Now (RX) | FreeDV QMX page: fixes no/very weak waterfall |
| QMX AGC | All other AGC values | as above | Leave default | Now | Change one thing at a time |
| QMX AGC | AGC On/Off | On | Off only if Threshold 0 doesn't help | Fallback | Hypothesis, not documented |
| QMX | Mode | Digi (was) | LSB on 40 m / USB on 20 m | Now (done) | FreeDV QMX page + manual 2.7 |
| QMX | RX filter | ? | Widest (about 3 kHz) | Now | FreeDV manual 2.6 (RADE is 1.5 kHz wide) |
| QMX | VOX | On (Digi use) | Off | RX testing | Our safety choice |
| QMX | Menu > SSB > Input | ? (Mic?) | USB | Phase 2 (TX) | FreeDV QMX page: SSB audio must come from USB |
| QMX | TX AGC / EQ | On | Optional Off | Phase 2 (TX) | FreeDV QMX page: "may" help, not required |
| FreeDV (Mac) | Radio Freq box | 7.1587 | Actual frequency (7.1815) | Now | No CAT, so Reporter shows what you type |
| FreeDV (Mac) | Radio control | No PTT/CAT | Hamlib "QRPLabs QMX", 115200, PTT = CAT | Phase 2 / CAT | FreeDV QMX page (serial rate must be set) |
| FreeDV (Mac) | Tools > Options > Rig Control | off | "Use USB/LSB instead of DIGU/DIGL" | With CAT | FreeDV QMX page (else QMX goes Digi on TX) |

## Headline Results
### Dual audio path: RESOLVED, 2026-11-15 (+ Bose NC 700, 2026-11-24)
- TX: .multiRoute, preferred input built-in mic → IN iPhone mic / OUT QMX (tested in Digi mode with VOX at 0.9; must be redone in SSB mode with QMX SSB Input = USB).
- RX: .playAndRecord + .allowBluetoothA2DP, preferred input radio → IN QMX / OUT Bluetooth headphones picked by hand.
### On-device decode, 2026-11-24
- File decoder: 63.2x, sync 92.4%, SNR 28.3 dB, 2 EOO, 55.0 s speech; clear by ear. PHASE 0 DONE.
- Streaming receiver: identical results, 0.277 ms per 20 ms chunk.
- Live RX: running; first band-noise reading -51.8 dBFS (likely taken in Digi mode, before AGC/mode questions).

## Decisions Made (with date)
- 2026-11-14: Name SkipZone Comms ("SkipZone Comms: FreeDV RADE", "Digital voice for HF radio", "Talk through the skip zone."). RADE only. Original icon, no FreeDV logo. Free.
- 2026-11-14: handoff.md rewritten after every 4th prompt + at "wrap up"/session end.
- 2026-11-15: Primary rig QMX (USB-C). Second rig FT-891 + Digirig. RADE library freedv/rade_c (BSD). Own build script; vendor/ never modified.
- 2026-11-24: Real app; szc_ prefix; bridging header only szc_*.h; iPhone/iPad, iOS 18.0; bundle com.salvatorepuccimancuso.SkipZoneComms.
- 2026-11-24: Repo stays in iCloud for now. Skip Xcode "recommended settings" for now.
- 2026-11-24: Playback safety: speech muted when output is radio-like; radio input never wired to output.
- 2026-11-24: Git ignores vendor/, Spikes/ios-build/work+out, xcuserdata/, .DS_Store, *.keys, two reference PDFs.
- 2026-11-24: Phase 1 in three tested steps; stream input scale x4.0; backups in SkipZoneComms/backup/.
- 2026-11-24: Live RX design: no class (LiveRx struct + free functions, rxQueue, Mutex/Atomic, 0.3 s jitter buffer). Tabs Live RX + Tests.
- 2026-11-24: RADE uses SSB mode (LSB < 10 MHz, USB above), never QMX Digi.
- 2026-11-24: Diagnose with official FreeDV on the Mac as the reference receiver (A/B) before blaming our code.

## FreeDV Reporter calling frequencies (2026-11-24)
- 160 m 1.870 LSB | 80 m 3.625, 3.643, 3.693, 3.697, 3.803 LSB | 60 m 5.4035, 5.3685 USB
- 40 m 7.177, 7.197 LSB | 20 m 14.236 USB (most common), 14.240 | 17 m 18.118 | 15 m 21.313 | 12 m 24.933 | 10 m 28.330, 28.720 USB | QO-100 10489.640 USB
- Observed live: US net 7.1815 LSB (Tuesday evening); 7.083 (VK/ZL); 7.180/7.192 (Japan).
- App idea (not requested): built-in band/frequency picker for new operators. (DONE as the D4b frequency sheet.)

## Status
- Done (2026-11-14/15): PLT blessing; Lee's app studied; Route Probe runs 1-4; audio matrix; license audit; Mac decode; iPhone libraries.
- Done (2026-11-24): file decoder; real Xcode project; on-device decode; PHASE 0 DONE; .gitignore; commit b359ba9; Phase 1 steps 1-2 verified; step 3 built and running; FreeDV 2.4.1 installed on the Mac and set up for RX-only A/B.
- Done (2026-11-24, 20:22): FIRST LIVE ON-AIR RADE SYNC in SkipZone Comms on the iPhone (details in MILESTONE above). QMX audio issue resolved by power cycle + USB replug.
- In progress: by-ear confirmation with the Bose; commit.
- Blocked: Lee's Swift code.

## Environment
- Mac: Apple Silicon MacBook Pro, Xcode 27.2, iPhoneOS 27.2 SDK, Homebrew build tools, FreeDV 2.4.1 (installed 2026-11-24). Mic: Yeti Stereo Microphone. Headphones on Mac: "External Headphones".
- Test devices: iPhone 16 Pro Max "W6SAL" (iOS 27.0.1); iPad (iOS 27.0.1).
- Radios: QMX ("QMX Transceiver", 48 kHz stereo USB audio, latest SSB firmware). FT-891 + Digirig Mobile. Dummy load.
- Headphones: AirPods Pro; Bose NC 700.
- Repo: ~/Documents/Personal/Sal/programming/SkipZoneComms (main). iCloud-synced.

## Files and Code Map
- handoff.md; .gitignore.
- SkipZoneComms/SkipZoneComms.xcodeproj/project.xcproj (backup SkipZoneComms/project-20261124.xcproj.bak); SkipZoneComms/backup/.
- SkipZoneComms/SkipZoneComms/: MyApp.swift; ContentView.swift (tabs); LiveRx.swift; LiveRxView.swift; DecodeTestView.swift; DecodeTest.swift; StreamTest.swift; SkipZoneComms-Bridging-Header.h; offair_8k.wav.
- Spikes/ios-build/helpers/: szc_rade_decode_file.c/.h; szc_rade_rx_stream.c/.h. Spikes/ios-build/build-ios.sh.
- Spikes/RouteProbe*, Spikes/backup/, Spikes/logs/; docs/Phase0-Audio-Matrix.md, docs/License-Audit-rade_c.md, docs/Phase1-Bench-Test-FT891-to-QMX.md (bench test checklist, 2026-11-25).
- Upload 2026-11-25: "FT-891 Digital Modes Setup Guide.md" (Sal's FT8/JS8 settings for FT-891 + Digirig DR-891).
- vendor/rade_c (@ 77980d6), vendor/radae_nopy (git-ignored).
- Local-only PDFs: "FreeDV for iPhone and iPad.pdf", USER_MANUAL.pdf (sections 2.6, 2.7, 16.8 read).
- Uploads this session: "(91) FreeDV Reporter.pdf"; "Getting Started – QMX _ FreeDV.pdf" (settings summarized above).
- Claude doc for Peter: https://claude.ai/artifact/HwFuYoSbmoEvA6xhoTtrAd (draft).

## Open Questions (who said what)
- Does setting the QMX AGC threshold to 0 restore a normal waterfall/level in FreeDV? Then in our app? (Next test.)
- FreeDV "Switch to Analog": band noise or silence? (Asked; unanswered.) If silence even after AGC change: check macOS Privacy & Security → Microphone for FreeDV, and Audio MIDI Setup input volume for QMX Transceiver.
- Should our app show a "low input level" warning (e.g. below about -70 dBFS) and/or offer a gain trim? (Idea, after diagnosis.)
- Phase 2 (TX) via QMX SSB: QMX SSB Input = USB; VOX keying from USB audio in SSB mode?; TX level; CAT PTT over USB serial from iOS (open feasibility question).
- FARGAN re-warm between overs; band-audio monitor toggle; "Hang risk" from session calls on main.
- Commit status (step 2 unconfirmed, step 3 uncommitted).
- Peter doc cc list + new results; Peter's iPhone dead ends; EOO text format; Lee collaboration.
- iCloud duplicate folders; Bluetooth pick persistence; wired headphones; FT-891 Data VOX; VOX attack/hang; domain/trademark; GitHub; Xcode recommended settings.

## Session 2 ended 2026-11-24 ~20:30 (Sal resumes in the morning)
- New feature request from Sal: the screen must NOT auto-lock while receiving. Sal OK'd; WRITTEN 2026-11-24 (not yet built/tested): LiveRxView.swift now imports UIKit and sets UIApplication.shared.isIdleTimerDisabled = true after a successful Start, false on Stop and on leaving the Live RX tab. Backup: SkipZoneComms/backup/LiveRxView-20261124.swift. (UIKit import needed because SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY = YES hides transitive imports.) Later option: a "Keep screen on" toggle; background audio (UIBackgroundModes audio) is a separate, bigger decision (Lee's app does background capture).
- Why it matters: without background audio mode, iOS suspends the app when the screen locks, which stops Live RX.

## Next Steps (first step only is required)
000. Sal: commit (see Status at rewrite 13), then pick the next feature (a-e above).
00. (Done 2026-11-25) Audio card + presets tested on the bench: working.
0. (Done 2026-11-25) Bench test per docs/Phase1-Bench-Test-FT891-to-QMX.md. Remember to revert FT-891 11-05 SSB MIC SELECT and 16-01 HF SSB PWR afterward.
1. Sal: Cmd+R on W6SAL; confirm the screen stays on while Live RX runs and auto-locks normally after Stop. Test plan (Sal, 2026-11-24): 20 m DAYTIME, 14.236 MHz USB (QMX in USB, AGC on, VOX off; check FreeDV Reporter for activity; power-cycle QMX + replug USB if audio goes silent).
2. Sal: in Live RX tap Choose headphones → Bose NC 700, keep receiving (7.1815 LSB evenings, 14.236 USB daytime), confirm intelligible speech by ear; note SNR/sync and whether EOO increments at the end of overs.
3. Commit: "Phase 1 step 3: first live on-air RADE decode on iPhone (QMX, 7.1815 LSB)".
4. Update Peter's results doc (on-device decode, streaming, live on-air sync); decide cc list; tell PLT it works (they offered an alternative-software listing once something works).
5. Phase 1 extras: waterfall, SNR meter, FreeDV Reporter RX reporting; consider a "low input level" hint and optional gain trim (QMX band noise is quiet; signals bring the level up).
6. Option 2 (dummy-load local test) now optional; still useful as a repeatable bench test and Phase 2 prep.

## QMX receive-audio notes (2026-11-24)
- QMX USB audio runs very quiet on plain band noise (FreeDV waterfall black between signals); a transmitting station fills the waterfall (incl. surrounding noise). Normal for this setup; RADE decodes on SNR, not loudness.
- AGC must stay ON (AGC off → no audio to the computer at all). AGC Threshold S 8 → 0 made no difference; restored to 8.
- macOS offers no input volume control for the QMX (fixed digital level). iOS has none either.
- If audio goes silent after QMX menu changes: power-cycle the QMX and replug USB.

## Related Project: JS8 Mobile / SkipJS8
- ~/programming/js8-mobile; on air 2026-10-15 with the QMX (Digi mode, VOX). Lessons: one serial audioQueue; TX stereo at hardware rate; uploads read-only; repos out of iCloud.

## Gotchas Learned
- Web fetch is turned off in this Cowork workspace (2026-11-25): Sal downloads files (curl on his Mac); Claude must not fetch via bash.
- Xcode 27 member import visibility: every NEW Swift file must import each module whose members it touches (AVFAudio for AVAudioPlayerNode.volume, UIKit, CoreGraphics...), even if another file already imports it. (2026-11-25)
- Xcode: Cmd+B only builds (silent "Build Succeeded"); Cmd+R (▶) is what installs and relaunches on the iPhone. Always say Cmd+R when Sal needs to test on device. (2026-11-25)
- Backups: use cp -n and check the name is free; an older MapView-20261125b.swift was overwritten once. (2026-11-25)
- QMX default settings can give FreeDV no/very weak waterfall; fix reported by FreeDV: QMX AGC threshold = 0. (Being verified.)
- QMX Digi mode = single carrier (FT8/FT4/JS8 only); RADE needs SSB mode. QMX SSB TX audio source must be set to USB (Menu > SSB > Input).
- FreeDV with Hamlib "QRPLabs QMX" needs an explicit serial rate and "Use USB/LSB instead of DIGU/DIGL".
- FreeDV sideband = SSB convention. 7.1815 LSB = busy US evening net.
- Evening 40 m into the Bay Area can be unreadable even for full stations (W6DJ); use a reference receiver (FreeDV) or a local signal before blaming code.
- Xcode 27: Untitled Project → Cmd+S; nested .git (delete); multiplatform by default; project.xcproj editable.
- Default MainActor isolation: audio callbacks from nonisolated functions; no captured-var mutation in AVAudioConverter input block.
- Keep .swift backups outside the synced app folder.
- QMX USB audio = 48 kHz 2 ch. Live RX silent until sync. Orange status-bar dot = input in use.
- Radios appear as WIRED HEADSET; read the route back after setPreferredInput. Bluetooth needs .allowBluetoothA2DP + manual pick.
- QMX VOX (Digi mode) keys at -0.9 dBFS; RX audio about -120 dBFS while transmitting.
- Never feed RX audio into the radio.
- rade_c build/script gotchas (brew tools, gnubin, rsync, || true); rade_api.h never in the bridging header; rade_c single context.
- iCloud "dataless" files block Claude's sandbox (Read/Grep/PDF pages work); Sal runs builds and git. Web fetch disabled; WebSearch works.
