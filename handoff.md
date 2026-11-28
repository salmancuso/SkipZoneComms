# SkipZone Comms handoff.md
Session: 2 (ended 2026-11-25, ~22:00 local; "wrap up")
Date: 2026-11-27 (rewrite 33; rewrite 32 was the full consolidation, previous long version saved as backup/handoff-20261125-rewrite31-final.md)
Phase: 1 (Receive) COMPLETE incl. UI pass D. Next: E = Phase 2 (Transmit) planning.
Prompts since last update: 3
- 2026-11-27 (rewrite 33 note): Sal approved the plan answers: TX timeout default 2 min; built-in iPhone mic first; start with TX-0. Handoff committed ("handoff: session 2 wrap-up (rewrite 32)" requested).
- 2026-11-27 TX-0 WRITTEN (not yet built): Spikes/ios-build/helpers/szc_rade_encode_file.c/.h (adapted from rade_c rade_tx_wav.c, BSD notice kept; lpcnet_encoder_create + lpcnet_compute_single_frame_features → rade_tx; callsign into EOO via rade_text_generate_tx_string(rt, call, len, syms, rade_n_eoo_bits) + rade_tx_set_eoo_bits, like freedv-backend; real part × 16384 → 8 kHz WAV). Bridging header + szc_rade_encode_file.h. New TxTest.swift: runTxLoopbackTest(callsign:) = decode offair clip → encode with callsign → stream-decode our own file. StreamTest: optional fileURL/outName params (defaults unchanged). DecodeTestView: purple "TX encoder test (loopback)" button + card (speed, frames, callsign sent/decoded, play read-back speech, ShareLink of tx_test_rade_8k.wav for FreeDV on the Mac). Backups: StreamTest-20261127, DecodeTestView-20261127, SkipZoneComms-Bridging-Header-20261127.
- TX-0 RESULT 2026-11-27 17:05 (VERIFIED on iPhone): encode 55.0 s speech in 0.3 s (202x real time), 459 modem frames + EOO; our receiver read it back at 97.6% sync, SNR 35.0 dB, EOO 1, callsign decoded W6SAL, 54.7 s speech. First run had EOO 0 / no callsign: the file ended right at the EOO and the receiver's last partial block was never processed → FIX: 1 s of silence after the EOO (szc_rade_encode_file.c, backup Spikes/backup/szc_rade_encode_file-20261127.c). Lesson for live TX added to docs/Phase2-TX-Plan.md: stay keyed ~0.5-1 s after the EOO. Sync % dipped 99.3 → 97.6 only because the silent tail counts as unsynced.
- TX-0 remaining: independent check, decode tx_test_rade_8k.wav in FreeDV 2.4.1 on the Mac (Share button). Then commit, then TX-1.
- (Earlier) Needs build-ios.sh re-run (new C helper goes into librade.a). Linker risk: lpcnet_encoder_create / opus_select_arch must be in libopus.a (Opus built with --enable-dred, which should include dnn/lpcnet_enc.c).
- 2026-11-27: Phase 2 plan DRAFTED at docs/Phase2-TX-Plan.md (steps TX-0 offline encode → TX-1 play RADE file into QMX on dummy load → TX-2 live mic + EOO callsign → TX-3 Reporter/timeout/reminder/level → TX-4 on air). Awaiting Sal's review + answers (timeout default 2 min? built-in mic first? start TX-0?).

## Update Rule (read first)
- Claude reads this file FIRST at the start of every chat.
- Claude counts Sal's prompts. After every 4th prompt, Claude rewrites this whole file (never a partial diff), resets the counter to 0, and says "handoff.md updated" in one line.
- Also update on "wrap up" or at the natural end of a session.
- Each rewrite bumps the Date. Bump the Session number only when a new chat starts.
- If something looks stale or contradictory, flag it under Open Questions; do not guess.
- This file wins over other notes unless Sal says otherwise.
- Make a dated backup (cp -n, check the name is free) before editing important files. Backups: SkipZoneComms/backup/ (Swift) and backup/ (handoff).

## Where We Stopped (pick up here)
- ALL of D (UI pass, D1-D8) is built, verified on Sal's iPhone, and committed (CONFIRMED by git status on 2026-11-27: only handoff.md + a handoff backup were uncommitted).
- git status also says "Your branch is based on 'origin/main', but the upstream is gone" (the remote branch no longer exists). Harmless for local work; decide later whether to set up GitHub (Open Questions).
- Not yet proven live: online callsign lookup on a REAL decode (callook for US calls, HamQTH for others). HamQTH login itself works on device.
- Claude proposed E (Phase 2 TX plan as a markdown file in docs/). Sal hasn't answered yet; he went to bed.

## Current Goal
Write the Phase 2 (Transmit) plan (docs/Phase2-TX-Plan.md) with Sal's OK, then a small TX spike.

## Next Steps (first step only is required)
1. Sal: run `git status` in the repo to confirm D8 is committed (commit if not).
2. Claude: with Sal's OK, write docs/Phase2-TX-Plan.md covering: TX audio path (headset/iPhone mic → RADE encoder → USB out to radio; spike first), rade_c TX API + EOO callsign TX (rade_text_generate_tx_string, BSD), PTT (radio VOX first, QMX Menu > SSB > Input = USB; CAT later; hold-to-talk timeout), TX level/ALC for QMX and FT-891, Reporter tx_report "Transmitting" (reporterSetTransmitting exists), first-PTT "quiet the iPhone" reminder, dummy-load bench test (iPhone → QMX TX → FT-891 RX with FreeDV on the Mac as reference receiver).
3. Prove the callsign lookup on a live decode (bench: FreeDV on Mac → FT-891 → QMX → iPhone, or on air).
4. Update Peter's results doc (https://claude.ai/artifact/HwFuYoSbmoEvA6xhoTtrAd): on-device decode, live on-air sync, callsign decode incl. his own VK3TPM from FDV_offair.wav, Reporter, map. PLT offered an alternative-software listing once something works.
5. Optional polish: hide Last heard distance under 1 mile (own call shows "0 mi"); smaller input tap buffer (4096 → 1024 frames) for evenly spaced waterfall rows (touches audio path; do carefully).

## Decisions Made (with date)
- 2026-11-14: Name SkipZone Comms ("SkipZone Comms: FreeDV RADE", subtitle "Digital voice for HF radio", tagline "Talk through the skip zone."). RADE only (no codec2 modes). Original icon, no FreeDV logo. Free, no ads.
- 2026-11-15: Primary rig QMX (USB-C). Second rig FT-891 + Digirig. RADE library freedv/rade_c (BSD). Own build script; vendor/ never modified.
- 2026-11-24: Real app; szc_ C prefix; bridging header only szc_*.h; iPhone + iPad, iOS 18.0; bundle com.salvatorepuccimancuso.SkipZoneComms. Repo stays in iCloud for now.
- 2026-11-24: Playback safety: speech muted whenever the output is radio-like (.headphones/.usbAudio/.lineOut); radio input never wired to output.
- 2026-11-24: RADE uses SSB mode (LSB below 10 MHz, USB above; 60 m USB), never QMX Digi. Use official FreeDV on the Mac as the A/B reference before blaming our code.
- 2026-11-24: No classes: structs + free functions, rxQueue, Mutex/Atomic globals.
- 2026-11-25: UI Direction A ("Field Radio") chosen from the mockups. Tabs COMMS, MAP, LOG, STATION. Screen title "SkipZone Comms" (tab label stays COMMS).
- 2026-11-25: INCLUSIVE AUDIENCE (Sal): the app is for anyone interested in ham radio. Never write "Scout(s)", "JOTA" or "Jamboree" in the app, docs, store listing, mockups or this file. Use "new operators", "club stations", "field days". Sal will edit the Project Instructions himself (the kickoff brief still mentions them).
- 2026-11-25: FreeDV calling frequencies are suggestions, not rules; users can type any frequency.
- 2026-11-25: Contact log = JSON file + Codable structs (no SwiftData, which needs classes). Exports always UTC.
- 2026-11-25: ADIF: MODE DIGITALVOICE, SUBMODE FREEDV (official since ADIF 3.1.6); "RADE V1" in COMMENT.
- 2026-11-25: cty.dat bundled in the app. PERMISSION from Jim Reisert, AD1C (per Sal, 2026-11-25; country-files.com publishes no license). Sal keeps the email. Credit shown in Station > More.
- 2026-11-25: Online lookup = callook.info (US, no account) then HamQTH (free account; password in iOS Keychain). Names + city/state only, never street addresses. QRZ (paid XML) maybe later.

## Done
- 2026-11-14/15: PLT blessing (Peter Marks VK3TPM); Lee's app studied; dual-audio Route Probe (RX: .playAndRecord + A2DP, radio as input, headphones picked by hand; TX: .multiRoute, iPhone mic in / QMX out, tested in Digi + VOX, redo in SSB); license audit; iPhone static libs.
- 2026-11-24: on-device file decode (63x realtime); Xcode project; streaming receiver; FIRST LIVE ON-AIR RADE SYNC 20:22 (QMX, 7.1815 LSB, SNR -2.1 dB). QMX silence was a stuck state (power-cycle + replug USB).
- 2026-11-25 ~10:45: two-radio BENCH TEST PASSED (FreeDV Mac → Digirig → FT-891 USB 5 W dummy load → QMX → iPhone → Bose). Lesson: radios must be on exactly the same frequency; FreeDV Rig Control "No frequency or mode changes" (Start Modem flipped the FT-891 to DATA).
- 2026-11-25: audio trim, speech volume, 3-band EQ, presets; keep screen awake while receiving.
- 2026-11-25 A: tuning warning (sync && |offset| > 30 Hz for 2 s).
- 2026-11-25 B: waterfall (512-pt FFT, 0-3 kHz, FreeDV colors, 1.5 kHz marker).
- 2026-11-25 C1: FreeDV Reporter client (own Socket.IO/Engine.IO v4 over URLSessionWebSocketTask, wss works); GPS grid.
- 2026-11-25 C2: EOO callsign decode (freedv-backend rade_text + LDPC, BSD). Decoded VK5KVA, VK3TPM offline and W6SAL live.
- 2026-11-25 C3: Map tab with Reporter stations; "game mode" shots/sonar animations; red me→TX lines removed.
- 2026-11-25 mockups: canvas https://claude.ai/artifact/3WVYFR5XQfwt4CSaMm4U1X (private). Rows: A, B, "Direction A v2 (chosen)" with COMMS, Frequencies, Log, Export, Station, Callsign info.
- 2026-11-25 D1: smooth waterfall (LiveWaterfallView redraws on new rows, 50 ms poll).
- 2026-11-25 D2: Local/UTC + Imperial/Metric (DisplayFormat.swift); Map Last TX formatted.
- 2026-11-25 D3: tabs COMMS/MAP/LOG/STATION; Tests → Station > More > Diagnostics.
- 2026-11-25 D4: RX keeps running across tabs (LiveRxBackground.swift); Last heard card; frequency tile + quick-reference sheet (FreeDV HF + ARRL VHF/UHF calling, custom entry with live band/sideband); headphones tile (device name, tap anywhere for Apple's picker); status strip + collapsible Details/Audio; presets drop-down.
- 2026-11-25 First-run setup (SetupView.swift, 7 steps): welcome, who's operating (licensed / with licensed control operator), callsign + grid (GPS), radio + headphones, Quiet the iPhone (3 required checkboxes), FreeDV Reporter consent, ready. Station > More > "Run setup again".
- 2026-11-25 D5: PTT "HOLD TO TALK" button on COMMS (disabled until Phase 2); Station > Transmit placeholder (PTT method: Radio VOX). COMMS order: title → Frequency/Listening tiles → Start/Stop → waterfall → PTT → Last heard → status/Details/Audio.
- 2026-11-25 D6a: contact log (LOG button on Last heard, LOG tab by day, add/edit/delete). D6b: ADIF/CSV export by range via share sheet with pre-filled subject + message.
- 2026-11-25 D7a: offline country + flags from cty.dat (343 of 346 entities mapped; 1A, 1S, BS7 → 🌐; England/Scotland/Wales flags). D7b: online lookup + callsign info sheet; HamQTH login verified.
- 2026-11-25 D8: all AVAudioSession setCategory/setActive/setPreferredInput calls on a serial background queue; purple Hang Risk warnings gone.

## App Code Map (SkipZoneComms/SkipZoneComms/, synced folder: files here auto-compile and bundle)
- MyApp.swift: @main.
- ContentView.swift: TabView COMMS (LiveRxView), MAP (MapView), LOG (LogView), STATION (StationView); startReporterIfEnabled on appear; runLiveRxBackgroundLoop task; fullScreenCover SetupView while setupComplete == false.
- LiveRx.swift: LiveStatus, liveStatus Mutex, rxQueue, input trim, LiveRx struct (engine, player, eq, rx, radioName, sampleRate), audioSessionQueue + onAudioSessionQueue (D8), prepareSessionForPicker, currentRouteText, configureLiveRxSession(+Blocking), startLiveRx (player → EQ → mixer; tap 4096 frames), stopLiveRx, makeSpeechEQ, applySpeechAudio, processLiveChunk (trim → level → 8 kHz → waterfallPush → szc_rx_push → EOO callsign decode → Reporter rx_report + map shot), speech jitter buffer 0.3 s.
- LiveRxBackground.swift: activeLiveRx global; liveRxBackgroundTick (safety mute + 10 s rx_report); stopActiveLiveRx (used by Diagnostics).
- LiveRxView.swift: COMMS screen. Old cards kept unused/commented for reference.
- CommsCards.swift: LastHeardCard (flag/country/name line, LOG button, tap → callsign sheet), FrequencyTile, FrequencySheet (custom entry + calling lists), HeadphonesTile, PTTButton, helpers (mhzTextToHz, sidebandFor, quickBandName, gridForCallsign, distanceMeters, currentOutputIcon), QuickFrequency lists.
- Waterfall.swift: FFT rows, makeWaterfallImage, WaterfallView, LiveWaterfallView.
- AudioPresets.swift: Flat, Voice Booster, Clarity, Warm, Easy Listening, Loud & Clear ("Noisy rooms and field days").
- DisplayFormat.swift: parseReporterTime, formatClock, formatReporterTime, formatDistance.
- Reporter.swift: FreeDV Reporter client (reporterStart/Stop, SetFrequency, SetMessage, SetTransmitting for Phase 2, SendReceive).
- StationMap.swift: ReporterStation table, applyReporterEventJSON, map shots, callsign→grid memory, hamBands/bandName.
- MapView.swift, MapEffects.swift: Map tab + animations.
- Maidenhead.swift: grid math, gridCenter, currentGridFromGPS (CLServiceSession).
- StationView.swift: callsign, grid + GPS, frequency, Transmit placeholder, Display (Local/UTC, units), FreeDV Reporter, Callsign lookup (toggle, HamQTH user, password → Keychain, test login), More (Diagnostics, AD1C credit, Run setup again).
- SetupView.swift: first-run setup; looksLikeCallsign.
- ContactLog.swift: LogContact, contact-log.json in Documents, load/save/add/update/delete, makeContactDraft, hzToMHzText.
- LogView.swift: LOG tab, ContactEditView, Export button. LogExport.swift: ADIF/CSV, ranges, LogExportView (ShareLink with subject/message).
- CallsignCountry.swift + cty.dat: offline DXCC lookup + flags. CallsignLookup.swift: callook/HamQTH + 30-day cache (Caches/callsign-lookup-cache.json), bearingDegrees, compassPoint. CallsignInfoView.swift: callsign sheet. Keychain.swift: keychainSave/Read/DeletePassword.
- DecodeTest.swift, DecodeTestView.swift, StreamTest.swift: Diagnostics (file + stream decode of offair_8k.wav).
- SkipZoneComms-Bridging-Header.h: szc_rade_decode_file.h, szc_rade_rx_stream.h, szc_callsign.h.
- Native helpers: Spikes/ios-build/helpers/ (szc_rade_decode_file, szc_rade_rx_stream, szc_callsign, freedv_backend/ BSD copies, util/logging/ulog.h stub); Spikes/ios-build/build-ios.sh (C + C++20 loop → librade.a, libopus.a in out/). App links -lrade -lopus -lc++ (device).
- docs/: Phase0-Audio-Matrix.md, License-Audit-rade_c.md, Phase1-Bench-Test-FT891-to-QMX.md.

## Settings keys (UserDefaults / @AppStorage)
stationCallsign, stationGrid, stationFrequencyMHz (default "14.236"), stationMessage ("SkipZone Comms (iPhone)"), reportingOn, gridDigits; timeShowUTC, unitsMetric; inputTrimDb, speechVolumeDb, eqBassDb, eqMidDb, eqTrebleDb; commsDetailsOpen, commsAudioOpen; setupComplete, licenseMode, quietAcknowledged; callsignLookupOn, hamqthUsername (password in Keychain: service com.salvatorepuccimancuso.SkipZoneComms, account "hamqth"); mapBand, mapSameFrequency; callsignGridCache.

## Licensing and Credits (for the Acknowledgements screen, still to build)
- rade_c / radae (BSD-2), Opus/LPCNet/FARGAN (BSD), KISS FFT (BSD-3): David Rowe VK5DGR, FreeDV PLT, Peter Marks VK3TPM, Xiph.Org.
- freedv-backend rade_text, LDPC (BSD-2, Mooneer Salem K6AQ). Do NOT copy freedv-backend SocketIoClient.cpp (GPL/LGPL).
- cty.dat: Jim Reisert AD1C, used with permission.
- HamQTH data: "Data provided by HamQTH.com". callook.info (FCC data).
- Lee BX4ACP's RADE_decode (LGPL): no code copied; still no permission/answer.

## FreeDV Reporter protocol (from freedv-backend FreeDVReporter.cpp, BSD)
- wss://qso.freedv.org/socket.io/?EIO=4&transport=websocket. Frames: "0" open → send "40{auth}"; "42[event,data]"; "2" → "3".
- auth: role "report", callsign, grid_square, version "SkipZone Comms 0.1", rx_only, os, protocol_version 2.
- Client: freq_change {freq}, tx_report {mode, transmitting}, message_update {message}, rx_report {callsign, mode, snr}.
- Server: new_connection, remove_connection, tx_report (last_tx), rx_report, freq_change, message_update, bulk_update. One row per callsign: don't report from FreeDV and SkipZone Comms with the same call at once.

## Phase 2 (Transmit) notes so far
- QMX: SSB mode, Menu > SSB > Input = USB (TX audio from USB). TX AGC/EQ on by default (optional off). VOX keys around -0.9 dBFS in Digi mode (SSB VOX behavior untested).
- TX audio route proven in Digi mode only (.multiRoute, iPhone mic in, QMX out); redo in SSB with RADE.
- rade_c TX + EOO callsign TX via rade_text_generate_tx_string (BSD).
- reporterSetTransmitting already exists for "Transmitting" on qso.freedv.org.
- Open: whether iOS system sounds reach the radio during TX (setup asks users to silence the iPhone as a precaution); CAT PTT over USB serial from iOS (feasibility unknown); TX level/ALC.

## Radio Settings
### QRP Labs QMX mini: DEFAULT AGC settings (Sal's radio, read 2026-11-24)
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
| S9 sounds like S9 | (as shown on the radio) |
| AGC Display | On |
| AGC dB per bar | 3 |
Restore these values if a change makes things worse. AGC must stay ON (off = no audio to the computer). Threshold 0 made no difference; kept at 8.

### Settings to change for FreeDV / SkipZone Comms
| Where | Setting | Change to | When | Why / source |
| --- | --- | --- | --- | --- |
| QMX | Mode | LSB below 10 MHz, USB above (never Digi) | RX + TX | FreeDV QMX page; Digi is single-tone only |
| QMX | RX filter | Widest (about 3 kHz) | RX | RADE is about 1.5 kHz wide |
| QMX | VOX | Off for RX testing | RX | Safety |
| QMX | Menu > SSB > Input | USB | Phase 2 | FreeDV QMX page |
| QMX | TX AGC / EQ | Optional off | Phase 2 | FreeDV QMX page ("may" help) |
| FreeDV (Mac) | Rig control | Hamlib "QRPLabs QMX" 115200 PTT CAT, or "No frequency or mode changes" | Bench/TX | Avoid DATA/Digi flips |
| FreeDV (Mac) | Options > Rig Control | "Use USB/LSB instead of DIGU/DIGL" | With CAT | Else radio goes Digi/DATA on TX |
| FT-891 | 11-05 SSB MIC SELECT / 16-01 HF SSB PWR | REAR / 5 W for bench, revert after | Bench | docs/Phase1-Bench-Test-FT891-to-QMX.md |

### QMX notes
- USB audio 48 kHz 2 ch, very quiet on band noise (normal; RADE decodes on SNR). No input volume control on macOS or iOS.
- If audio goes silent after menu changes or a stuck state: power-cycle the QMX, then replug USB.
- Radios appear as a WIRED HEADSET on iOS; read the route back after setPreferredInput.

## FreeDV calling frequencies (Reporter list, 2026-11-24)
160 m 1.870 LSB | 80 m 3.625, 3.643, 3.693, 3.697, 3.803 LSB | 60 m 5.4035, 5.3685 USB | 40 m 7.177, 7.197 LSB (US net 7.1815 LSB evenings) | 20 m 14.236 USB (most common), 14.240 | 17 m 18.118 | 15 m 21.313 | 12 m 24.933 | 10 m 28.330, 28.720 | QO-100 10489.640. VHF/UHF calling (ARRL): 50.125/52.525, 144.200/146.520, 222.100/223.500, 432.100/446.000.

## Environment
- Mac: Apple Silicon MacBook Pro, Xcode 27.2, iPhoneOS 27.2 SDK, Homebrew tools, FreeDV 2.4.1, Yeti mic.
- iPhone 16 Pro Max "W6SAL" (iOS 27.0.1); iPad (iOS 27.0.1).
- Radios: QMX ("QMX Transceiver"), FT-891 + Digirig Mobile, dummy load. Headphones: AirPods Pro, Bose NC 700.
- Repo: ~/Documents/Personal/Sal/programming/SkipZoneComms (main, iCloud-synced). First commit b359ba9; many commits since (hashes not captured).
- vendor/ (git-ignored): rade_c @77980d6, radae_nopy, freedv-gui, freedv-backend (49006b0).
- Xcode project: SWIFT_DEFAULT_ACTOR_ISOLATION=MainActor, member import visibility ON, Swift 5 mode, synced app folder.

## Open Questions (who said what)
- Does the online lookup work on a real decode? (Login verified; lookup not yet seen live.)
- HamQTH setup in onboarding, or only in Station? (Claude asked 2026-11-25; Sal didn't answer. Currently Station only.)
- Reporter RX callsign shows "--" (likely because 10 s empty-callsign reports follow the named one; unverified).
- FARGAN re-warm between overs?
- Phase 2: iOS system sounds during TX; CAT PTT from iOS; VOX behavior in QMX SSB mode; TX level.
- Lee BX4ACP collaboration/permission; Peter's iPhone dead ends; domain/trademark ("SkipZone Comms"); move repo out of iCloud; Xcode "recommended settings".
- Sal to edit Project Instructions to drop Scout/JOTA wording.

## Gotchas Learned
- Web fetch is OFF in this Cowork workspace: Sal downloads files with curl on his Mac; Claude must not fetch via bash. WebSearch works.
- Xcode: Cmd+B only builds; Cmd+R installs and relaunches on the iPhone. Always say Cmd+R for device tests.
- Member import visibility: every new Swift file imports each module it uses (AVFAudio for player.volume, UIKit, CoreGraphics, AVKit...).
- Swift exclusivity: don't read and write the same optional var in one statement (URLComponents "overlapping accesses" error).
- Avoid `if let (a, b) = try? await ...` style; bind the tuple, then use .0.
- Backups: cp -n and check the name is free (an older MapView backup was overwritten once). Keep .swift backups outside the synced app folder.
- vDSP.DiscreteFourierTransform.transform on this SDK writes into inout arrays.
- Large frequency offsets make RADE lock on shifted carriers: good SNR, garbled speech. Match radios exactly.
- FreeDV Start Modem with Hamlib can flip the FT-891 to DATA; use "No frequency or mode changes".
- Default MainActor isolation: audio callbacks built in nonisolated functions; AVAudioSession work on audioSessionQueue.
- iCloud "dataless" files can block Claude's sandbox; Sal runs builds and git.
- Xcode "Failed to open file" popups after outside edits are editor glitches; reopen from the navigator.

## Related Project: JS8 Mobile / SkipJS8
- ~/programming/js8-mobile; on air 2026-10-15 with the QMX (Digi mode, VOX). Lessons: one serial audio queue; TX stereo at hardware rate; repos out of iCloud.
