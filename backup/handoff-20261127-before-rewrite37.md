# SkipZone Comms handoff.md
Session: 2 (ended 2026-11-25, ~22:00 local; "wrap up")
Date: 2026-11-27 (rewrite 33; rewrite 32 was the full consolidation, previous long version saved as backup/handoff-20261125-rewrite31-final.md)
Phase: 1 (Receive) COMPLETE incl. UI pass D. Next: E = Phase 2 (Transmit) planning.
Prompts since last update: 0 (rewrite 36, 2026-11-27 evening)

## WHERE WE STOPPED (rewrite 36, 2026-11-27) [read this block first]
- Phase 2 status: TX-0 (encoder), TX-1 (file → radio, both radios), TX-2a (streaming encoder), TX-2b (live PTT voice) all WORK. Live voice confirmed: iPhone → QMX → FT-891 + FreeDV on the Mac.
- Commits today: ae2dd4e (TX-0), b0e92be (TX-1 + TX level + QMX note), then TX-2a and TX-2b commits requested; Sal answered "yes" to the TX-2b commit (hash not captured).
- QMX key setting: Menu > SSB > Input = USB (not Auto). TX audio level 0 dB works on both radios.
- Open items, in suggested order:
  1. EOO callsign over the air: CONFIRMED MISSING 2026-11-27 (Sal: "no" W6SAL in FreeDV after a live over via QMX → FT-891; also none on the earlier file run via FT-891). Works in loopback and when FreeDV plays the TX-0 file directly, so the EOO content is right; something in the radio path or the end-of-over timing loses it. Next diagnostic: press Record in FreeDV (Mac) during a live over, share the WAV, and check whether the EOO frame arrives after the speech (and how long the signal lasts after release). Sal isn't prioritizing this yet.
  2. Mic EQ / gentle AGC for TX voice (Sal: voice a bit flat/dull; built-in iPhone mic, no processing yet). On the list for next session (Sal: "yes").
  3. Headphone picker after TX: verify the Listening On tile still picks Bluetooth after a PTT over (session restore).
  4. TX-3 polish: Reporter "Transmitting" check on qso.freedv.org, TX level guide in setup, QMX tip in help text, PTT "tap to toggle" option for long overs (idea).
  5. TX-4: first on-air two-way RADE contact (antenna, real power, frequency check).
- Rules held: inclusive audience (no Scout/JOTA wording), no em dashes, functions over classes, backups before edits, Sal OKs code first.
- TX-1 BENCH 2026-11-27 (in progress): app builds; TX-1 card works. Played RADE file at +5 dB (peak -1.0 dBFS) to "QMX Transceiver" (route check passed, full 56 s played), but the QMX did NOT key, in SSB (USB) or Digi mode. Digi mode is single-tone FSK only, so not keying there on RADE proves nothing.
- QRP Labs docs (SSB beta page qrp-labs.com/qmxp/ssbbeta.html; operation manuals 1.00.020/1.02; CAT ref 1.04.003): SSB VOX works with USB audio when SSB Input = USB; VOX settings apply to USB audio; disable the CAT timeout when using VOX; CAT "TX;" keys the radio (fallback); SSB source via CAT 0 = USB, 1 = two-tone test, 2 = mic.
- Sal's QMX SSB VOX settings as found (RESTORE values): VOX = On, VOX threshold = 20, VOX hold time = 10 (units unknown). CAT timeout: not yet checked.
- Tried: threshold 5 → intermittent keying; threshold min + hold max → "NOT WORKING"; iPhone volume max (asked) → Sal: still not transmitting in Digi or SSB. Sal frustrated: keying should have been proven before anything else (fair; SSB keying retest was flagged 2026-11-15 and deferred). Sal also saw the screen auto-lock during the test.
- Screen lock finding: not a regression. Diagnostics stops receive (stopActiveLiveRx clears the idle timer) and never had its own keep-awake, so the screen locks after the auto-lock time and iOS suspends the app, cutting audio mid-file. Likely contributor to "intermittent".
- TX-1 FIX WRITTEN 2026-11-27 (not yet built): TxPlayback.swift: keep screen awake while transmitting; resample RADE 8 kHz stereo → hardware rate (resampleStereo, AVAudioConverter) before the player (SkipJS8 lesson "TX stereo at hardware rate"); new startTxTestTone (1 kHz, 0.9 amplitude, Phase 0 Route Probe generator via AVAudioSourceNode at hardware rate, stereo); messages now show hardware rate and iPhone volume %. TxFilePlayer.player optional. DecodeTestView: "Send 1 kHz test tone (10 s)" button; Diagnostics keeps the screen awake while open. Backups TxPlayback-20261127, DecodeTestView-20261127c.
- Decision tree: tone keys solid → RADE path/level issue; tone doesn't key → route/QMX settings (compare to SkipJS8's working TX code in ~/programming/js8-mobile, not mounted here).
- Plan change: "prove keying on each supported radio" moves to the top of Phase 2.
- KEY FINDING 2026-11-27 ~18:00: the QMX will NOT transmit in SSB from ANY source: not from the iPhone, not from Mac system audio, and not from official FreeDV 2.4.1 on the Mac (Sal tried). SkipJS8 (Digi) still transmits fine. So this is the QMX's SSB transmit/keying setup or firmware, NOT SkipZone Comms code. QMX has no PTT button. Sal is (rightly) frustrated; next session start by: (1) reading the QMX firmware version + SSB menu on the radio, (2) asking QRP Labs groups.io about SSB TX via USB audio + VOX/CAT on the QMX (non-plus), (3) proving TX-1 on the FT-891 + Digirig instead (FT-891 VOX on rear/data audio), with the QMX + Mac FreeDV as the receiver.
- FT-891 SWITCH 2026-11-27: iPhone → Digirig → FT-891 (USB mode, 11-05 REAR, VOX on, 5 W, dummy load): the app's 1 kHz test tone KEYED the FT-891 and transmitted. TX route from the iPhone works on a real SSB radio. Next: transmit the RADE file at 0 dB, QMX + FreeDV on the Mac as receiver.
- MILESTONE 2026-11-27 ~18:15: FIRST RADE TRANSMISSION FROM THE iPHONE. iPhone (TX-1, RADE file, 0 dB) → Digirig → FT-891 (USB, VOX, 5 W, dummy load) → leakage → QMX → FreeDV 2.4.1 on the Mac: Sal "heard the entire file" (speech decoded). Waterfall shows many short black horizontal gaps (transmission dropouts, worst in the first ~10 s) = FT-891 VOX letting go between level dips; callsign box EMPTY (no W6SAL) and the label shows "unk" (FreeDV's sideband/mode label with no CAT, not the callsign). Signal spans ~0.3-2.6 kHz on the waterfall (likely strong leakage filling the QMX passband/AGC; check ALC/drive later).
- CORRECTION 2026-11-27: Sal's correct waterfall for that run is CLEAN (green sync, SNR 22 dB, RADE block ~0.7-2.2 kHz, no gaps); the striped one was a different run. No W6SAL at the end (Sal: not worried about the callsign for now). FT-891 VOX was OFF, yet it transmitted: something else keyed it (suspect the Digirig PTT line / RTS state when attached to the iPhone, or an FT-891 data PTT setting). UNRESOLVED; check whether the FT-891 sits in TX with the app idle before any antenna use.
- *** QMX SOLVED 2026-11-27 (Sal found it): QMX Menu > SSB > Input was "Auto"; set it to "USB" and the QMX now transmits the iPhone's RADE in SSB mode, with the TX audio level at 0 dB (no boost needed). "Auto" apparently doesn't select USB audio for SSB TX. This also explains why FreeDV on the Mac couldn't key it in SSB. ***
- COMMITTED 2026-11-27: b0e92be "Phase 2 TX-1: transmit RADE file + test tone, TX audio level setting; QMX needs SSB Input = USB" (11 files).
- TX-1 COMPLETE 2026-11-27: Sal confirmed iPhone → QMX (SSB, Input = USB) → FT-891 + FreeDV on the Mac: "loud and clear". Both directions proven: iPhone→FT-891→QMX/FreeDV and iPhone→QMX→FT-891/FreeDV.
- TX-2a WRITTEN 2026-11-27 (Sal: "yes"; not yet built): Spikes/ios-build/helpers/szc_rade_tx_stream.c/.h (opaque szc_tx: szc_tx_open(callsign) [EOO bits via rade_text like freedv-backend], szc_tx_close, szc_tx_modem_cap, szc_tx_end_cap, szc_tx_push(speech_16k floats → 8 kHz modem floats at 0.5 scale = TX-0 WAV level), szc_tx_end (zero-pad partial frame + EOO), szc_tx_modem_frames, szc_tx_callsign_set). Single RADE context: close szc_rx before opening szc_tx. Bridging header + szc_rade_tx_stream.h. TxTest.swift: runTxStreamTest (decode clip → read 16 kHz floats → push in 1365-sample chunks (~mic buffer) → end → +1 s silence → write WAV → stream-decode). DecodeTestView: indigo "TX streaming encoder test" button reusing the TX results card (title param). Backups TxTest-20261127, DecodeTestView-20261127e, Bridging-Header-20261127b. VERIFIED 2026-11-27 (Sal: "yes"): build-ios.sh clean; streaming test shows high sync, EOO 1, W6SAL decoded. Not yet committed.
- NEXT: TX-2b live PTT (proposed, awaiting OK): LiveTx.swift: PTT down → stop RX + close szc_rx → TX session (.multiRoute, built-in mic) on audioSessionQueue → refuse unless output is the radio → mic tap → 16 kHz → szc_tx_push on a serial txQueue → TX level + soft limit → hardware-rate stereo → player; Reporter tx_report true; PTT up → szc_tx_end (EOO + callsign) + 1 s silence → wait for playback → Reporter false → restore RX session and restart receive; 2-min timeout; first-press "quiet the iPhone" reminder; keep screen awake; PTTButton enabled (press-and-hold).
- Headphone picker bug 2026-11-27: after the TX tests, the Listening On tile couldn't select headphones; fixed by relaunching the app + reconnecting the headphones. Likely the session was left in .multiRoute (no Bluetooth). TX-2b now awaits the RX-session restore before restarting receive. Watch for it.
- TX-2b WRITTEN 2026-11-27 (Sal: "Lets test"; not yet built): new LiveTx.swift (LiveTx struct; txQueue; Atomic/Mutex globals txScheduledSamples, txPending, txPrimed, txGainLinear; startLiveTx: TX session (refuses unless radio output) → szc_tx_open(callsign) → engine: mic tap (4096) → conv16 → szc_tx_push → sendTxModem (level + soft limit → convOut to hardware rate → stereo → player, 0.3 s priming); endLiveTx: remove tap → szc_tx_end + 1 s silence (forced flush) → wait until played (≤6 s) → stop → close szc_tx; txTimeoutSeconds 120). CommsCards: PTTState enum (idle/starting/transmitting/ending), PTTButton press-and-hold via DragGesture(minimumDistance: 0), red TRANSMITTING state, disabled reasons. LiveRxView: pttDown (first press per session shows the "Quiet the iPhone" alert, then press again; stops RX + closes szc_rx; startLiveTx; Reporter transmitting true), pttUp (endLiveTx; Reporter false; restore RX session; restart receive if it was on), 2-min timeout in refresh, stop TX on leaving COMMS. PTT enabled only with a valid callsign + setup license step done. Backups CommsCards-20261127, LiveRxView-20261127.
- *** MILESTONE 2026-11-27: LIVE VOICE TRANSMIT WORKS. Hold PTT on COMMS, talk into the iPhone → RADE → QMX (SSB, dummy load) → FT-891 + FreeDV on the Mac: Sal hears his own voice. ***
- Sal feedback: (1) Listening On tile changed to long "Muted: output is the radio..." text during TX, pushing the PTT button down; FIXED: now just "Muted", one line (CommsCards HeadphonesTile). (2) TX voice sounds a bit flat/dull. There is NO mic preprocessing today (raw mic → LPCNet features). Note: the TX route uses the iPhone's BUILT-IN mic (preferred input in .multiRoute), not the Bose. Later idea: mic EQ (low cut ~120 Hz, presence lift 2-3 kHz) and/or gentle AGC/compressor, like FreeDV's Mic In EQ / Speex options. Not critical.
- Digirig/FT-891 check 2026-11-27: FT-891 is NOT in transmit while the app is idle; it keys only when the app sends audio (even with the FT-891 VOX switch off). Not a stuck PTT, so safe. Exact keying source still unknown (FT-891 data/VOX-type setting or the interface); note for the docs, not a blocker.
- NEXT: then TX-2 (live mic → RADE → radio while PTT is held, EOO callsign, ~1 s tail before unkey).
- SAL'S GOAL (2026-11-27): support ANY radio with a sound card (built in like the QMX, or via an interface like the Digirig). FT-891 + Digirig works. QMX in SSB is the open problem.
- QRP Labs (SSB beta page): the QMX expects USB audio at FULL amplitude; manual 1.04: VOX "rise threshold" = % of max level, default 60%. Sal's "VOX threshold 20 / hold 10" may be the Digi-mode VOX menu, not SSB. Sal to check the SSB menu (rise/fall threshold, VOX), CAT timeout, and firmware version.
- TX AUDIO LEVEL WRITTEN 2026-11-27 (Sal: "Yes"; not yet built): shared setting kTxLevelDb ("txLevelDb", -12..+10 dB, default 0) in Station > Transmit (slider + guide: QMX start +6 dB, FT-891 + Digirig 0 dB) and the TX-1 card (now uses the same key). 0 dB = RADE as encoded (-6 dBFS peak), +6 = full scale (like SkipJS8 TX level ~90), above +6 = soft limiter txSoftLimit (linear to 0.8, tanh ease to 1.0). Backups TxPlayback-20261127b, DecodeTestView-20261127d, StationView-20261127.
- (Superseded) Next fix: FT-891 VOX gain up + VOX delay longer (ride through RADE level dips and cover the EOO + 1 s tail), possibly app TX level a few dB higher; goal: no gaps and W6SAL in FreeDV.
- Why Digi works but SSB doesn't: in Digi mode the QMX transmits automatically when audio arrives; in SSB mode it needs VOX or a CAT "TX;" command to switch to transmit. The USB sound card only carries audio, not the transmit switch.
- RESULT after QMX power-cycle + USB replug (2026-11-27): the 1 kHz test tone KEYS the QMX in DIGI mode, but NOT in SSB mode. So the iPhone TX route + audio reach the QMX fine; the open problem is QMX SSB VOX not triggering on USB audio. Next: in SSB with SSB Input = USB, play the tone and press the QMX PTT button by hand (docs: PTT works in parallel with VOX) to see if USB audio is being transmitted in SSB at all; then check where the VOX settings live (SSB menu?) and the CAT timeout.
- 2026-11-27 (rewrite 34 note): TX-0 commit confirmed by Sal ("Phase 2 TX-0: on-device RADE encoder with EOO callsign, loopback verified (W6SAL)"). NOW: independent FreeDV check of tx_test_rade_8k.wav on the Mac (AirDrop from Diagnostics Share button; FreeDV 2.4.1 RADEV1, Start, Tools menu "Play File - From Radio" (menu wording unverified)). Expect speech + "W6SAL" in FreeDV's callsign/RX field.
- 2026-11-27 (rewrite 33 note): Sal approved the plan answers: TX timeout default 2 min; built-in iPhone mic first; start with TX-0. Handoff committed ("handoff: session 2 wrap-up (rewrite 32)" requested).
- 2026-11-27 TX-0 WRITTEN (not yet built): Spikes/ios-build/helpers/szc_rade_encode_file.c/.h (adapted from rade_c rade_tx_wav.c, BSD notice kept; lpcnet_encoder_create + lpcnet_compute_single_frame_features → rade_tx; callsign into EOO via rade_text_generate_tx_string(rt, call, len, syms, rade_n_eoo_bits) + rade_tx_set_eoo_bits, like freedv-backend; real part × 16384 → 8 kHz WAV). Bridging header + szc_rade_encode_file.h. New TxTest.swift: runTxLoopbackTest(callsign:) = decode offair clip → encode with callsign → stream-decode our own file. StreamTest: optional fileURL/outName params (defaults unchanged). DecodeTestView: purple "TX encoder test (loopback)" button + card (speed, frames, callsign sent/decoded, play read-back speech, ShareLink of tx_test_rade_8k.wav for FreeDV on the Mac). Backups: StreamTest-20261127, DecodeTestView-20261127, SkipZoneComms-Bridging-Header-20261127.
- TX-0 RESULT 2026-11-27 17:05 (VERIFIED on iPhone): encode 55.0 s speech in 0.3 s (202x real time), 459 modem frames + EOO; our receiver read it back at 97.6% sync, SNR 35.0 dB, EOO 1, callsign decoded W6SAL, 54.7 s speech. First run had EOO 0 / no callsign: the file ended right at the EOO and the receiver's last partial block was never processed → FIX: 1 s of silence after the EOO (szc_rade_encode_file.c, backup Spikes/backup/szc_rade_encode_file-20261127.c). Lesson for live TX added to docs/Phase2-TX-Plan.md: stay keyed ~0.5-1 s after the EOO. Sync % dipped 99.3 → 97.6 only because the silent tail counts as unsynced.
- TX-0 COMMITTED 2026-11-27: ae2dd4e "Phase 2 TX-0: on-device RADE encoder with EOO callsign, loopback verified (W6SAL)" (13 files). Working tree clean after.
- TX-0 COMPLETE 2026-11-27: FreeDV 2.4.1 on the Mac (Tools → Play File From Radio) decoded the iPhone-made tx_test_rade_8k.wav: green Modem sync, RADEV1, SNR 35 dB, RADE block 0.75-2.25 kHz, and the callsign box showed **W6SAL**. Independent proof the iPhone encoder + EOO callsign are FreeDV-compatible.
- File facts (Claude checked Sal's upload): 8 kHz 16-bit mono, 56.2 s, peak exactly -6.0 dBFS (rade_c's 6 dB headroom), RMS -9.8 dBFS, 1 s silent tail. For TX-1: QMX VOX keyed around -1 dBFS in Phase 0 (ignored -12 dBFS), so expect to need a few dB of TX level boost or a lower QMX VOX threshold.
- Note: FreeDV's FDV Reporting was ON during the file test (reports "W6SAL heard W6SAL"); turn it off for bench tests so it doesn't clash with the iPhone's W6SAL row.
- TX-1 WRITTEN 2026-11-27 (Sal: "yes"; not yet built): new TxPlayback.swift (TxFilePlayer struct; configureTxSessionBlocking on audioSessionQueue: .multiRoute, 48 kHz, preferred input built-in mic, REFUSES unless every output is radio-like; loadRadeFileForTx: 8 kHz mono → stereo, TX level gain capped +5 dB, clamp ±1; startTxFilePlayback / stopTxFilePlayback, which restores the RX-friendly session). DecodeTestView: red "TX-1: play RADE file to the radio" card (TX level slider -12..+5 dB with peak readout, confirmation checklist dialog, STOP button, countdown, auto-stop after file + 0.5 s, auto-stop on leaving Diagnostics). Backup DecodeTestView-20261127b. Bench: QMX USB/SSB, Menu > SSB > Input = USB, VOX on, dummy load, ≤5 W; FT-891 on same freq + FreeDV (Reporting off) as receiver.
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
- QMX SSB transmit from USB audio: Menu > SSB > Input must be "USB", NOT "Auto" (Auto never keyed from iPhone, Mac audio, or FreeDV). Verify the radio's TX audio source setting FIRST on any new radio before debugging the app. (2026-11-27)
- A screen auto-lock suspends the app and cuts off TX; keep the screen awake anywhere we transmit. (2026-11-27)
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
