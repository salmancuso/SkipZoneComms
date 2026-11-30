# SkipZone Comms handoff.md
Session: 3 (2026-11-27, ended ~evening; "stop here, document everything")
Date: 2026-11-27 (rewrite 37, full consolidation; previous version saved as backup/handoff-20261127-before-rewrite37.md, and the session 2 long version as backup/handoff-20261125-rewrite31-final.md)
Phase: 2 (Transmit). Live PTT voice transmit WORKS on the bench. Next: tail cut-off / EOO callsign over the air, mic EQ, then on-air contact.
Prompts since last update: 0 (rewrite 38 note, 2026-11-29)

## Update Rule (read first)
- Claude reads this file FIRST at the start of every chat.
- Claude counts Sal's prompts. After every 4th prompt, Claude rewrites this whole file (never a partial diff), resets the counter to 0, and says "handoff.md updated" in one line. Also on "wrap up" / session end.
- Bump the Date each rewrite; bump Session only when a new chat starts.
- If something looks stale or contradictory, flag it under Open Questions; don't guess.
- This file wins over other notes unless Sal says otherwise.
- Dated backups (cp -n, check the name is free) before editing important files. Swift backups: SkipZoneComms/backup/. C helper backups: Spikes/backup/. Handoff/doc backups: backup/.

## Session 4 (2026-11-29) [newest, read first]
- git status clean at start (wrap-up commit landed).
- FreeDV Record diagnostic (raw "From Radio" WAV, QMX TX → FT-891 RX → Digirig → Mac): the RECEIVE side into the Mac is badly overloaded: during the over RMS -1 dBFS, 37% of samples pinned at full scale (exact digital ceiling = clipping in the FT-891/Digirig/Mac input path), only 43% of energy in 0.7-2.3 kHz and 43% above 3 kHz (distortion). Noise floor -52 dBFS. Very likely why the EOO/W6SAL is missed and why the receiver drops the last speech (cut-off tail). FIX TO DO: lower the Digirig's input volume on the Mac (System Settings > Sound > Input) until FreeDV's Level meter sits mid-scale; maybe FT-891 ATT. Not yet done/verified.
- Decoded speech recordings (FreeDV "From Decoder", Sal noticed "lots of clipping"): speech RMS about -8 dBFS median, peaks at full scale, 5-20% clipped in loud parts. RADE reproduces the loudness of the encoder input, so this starts at the iPhone mic (raw, unprocessed, too hot). Both recordings in uploads (FDV_FromRadio_20261129-145350.wav, FDV_FromDecoder_20261129-145619.mp3, -145835.mp3).
- MIC PROCESSING WRITTEN 2026-11-29 (Sal: "I would love for you to add some mic AGC, limiter and level readout"; not yet built): LiveTx.swift processMic (16 kHz): 100 Hz Butterworth high-pass, AGC toward -20 dBFS RMS (gain -12..+18 dB, ~20 ms down / ~1 s up, holds below -55 dBFS), peak limiter at -3 dBFS (instant attack, ~50 ms release); MicProcState in Mutex; resetMicProc per over; readMicMeter. LiveRxView: mic readout under the PTT button while transmitting (in → out dBFS, AGC gain, bar with green target band, red if peaks hit -1 dBFS). StationView > Transmit: "Mic AGC + limiter" toggle (key micAgcOn, default on) and updated text (transmit works; QMX SSB Input = USB). Backups LiveTx-20261129, LiveRxView-20261129, StationView-20261129.

- Mic AGC built + verified: COMMS readout showed "in -21 → out -22 dBFS, AGC -1 dB" (mic level was already fine).
- Mac input fix: Digirig "USB Audio Device" input was +8.0 dB in Audio MIDI Setup; Sal lowered it; FreeDV Level meter now about 1/3 (receive overload gone).
- DECODED CLIPPING ROOT CAUSE: FreeDV's Speaker Level slider was at +20 dB (earlier screenshots showed 0 dB). Set back to 0 → decoded voice clean: -23 dBFS RMS, peak -1.5 dBFS, 0% clipped. Sal: "BETTER, not nearly as crisp... but understandable." Spectrum of decoded voice: ~79% energy below 500 Hz, ~5% 1-2 kHz, <1% above 2 kHz (muffled).
- W6SAL still NOT shown after a live over, even with the receive overload fixed. Waterfall shows energy outside the RADE band (0.25-0.75 and 2.25-2.9 kHz): distortion from FT-891 front-end overload (TX inches away; try ATT) or the QMX SSB TX AGC/EQ (try off). Next to test, one at a time.
- DECISION (Sal, 2026-11-29): don't depend on desktop FreeDV settings (can't control what other operators set); improve the app's own TX side.
- PRESENCE EQ WRITTEN 2026-11-29 (not yet built): LiveTx.swift biquads (BiquadCoeffs/BiquadState, biquadStep, peakingEQ, lowShelfEQ), low shelf 250 Hz -3 dB + peaking 3 kHz +6 dB Q 1.0 at 16 kHz, after the 100 Hz high-pass and BEFORE the AGC; verified response in Python (100 Hz -2.9, 500 Hz 0, 2 kHz +3, 3 kHz +6, 4 kHz +3.5, 6 kHz +0.5 dB). Toggle Station > Transmit "Voice presence EQ" (key micPresenceOn, default on). resetMicProc(agcOn:presenceOn:). Backups LiveTx-20261129b, StationView-20261129b.

- PRESENCE EQ RESULT (2026-11-29): Sal: "That sounds nothing like me. Yikes." Decoded spectrum shifted oddly (500-1000 Hz 15→37%, 2-3 kHz DOWN 0.6→0.3%, 4-8 kHz 0.6→2.7%). Lesson: RADE's neural vocoder (LPCNet features + FARGAN) rebuilds speech from a spectral envelope + pitch; classic SSB EQ distorts the identity of the voice instead of adding clarity. Feed it natural, clean, well-leveled speech. CHANGE: presence EQ default OFF (toggle kept as "experimental"); AGC + limiter + 100 Hz low-cut stay on. Verified: with EQ off Sal says "better" (FDV_FromDecoder_20261129-152752.wav). Current TX chain = 100 Hz low-cut → AGC (-20 dBFS target) → -3 dBFS limiter → RADE.
- *** 2026-11-29: W6SAL DECODED OVER THE AIR. With the FT-891 ATT ON, FreeDV showed W6SAL after a live PTT over from the iPhone (Sal: "Yes" to commit + W6SAL). Mic/TX commit done ("TX mic: low-cut, AGC, limiter, mic readout; presence EQ experimental (off)"). Root cause of the missing callsign: receiver front-end overload on the bench (QMX transmitting inches from the FT-891 into a dummy load), NOT the app. On the air, signals are far weaker; bench rule: use ATT / separation. The tail cut-off was likely the same cause (verify). ***
- qso.freedv.org: Sal sees nothing for W6SAL during a PTT over. Found: ReporterConfig.rxOnly was still TRUE (C1 default "flips to false when Phase 2 exists"), so the site treats us as "Receive Only" and ignores tx_report. FIXED 2026-11-29: rxOnly = false (Reporter.swift, backup Reporter-20261129). Also: Station "Report to qso.freedv.org" must be ON in the app, and Mac FreeDV reporting OFF (one row per callsign). VERIFIED 2026-11-29 16:08: qso.freedv.org row W6SAL · CM97bg · "SkipZone Comms 0.1" · 14.2450 MHz · Status "Receiving" (no longer "Receive Only") · TX Mode RADEV1 · Last TX 4:08:29 PM (the server recorded our transmission) · message "SkipZone Comms (iPhone)".
- Sal confirmed the site shows W6SAL "Transmitting" during PTT. COMMITTED 21ba32d "Reporter: report as TX-capable (rx_only false); Transmitting shows on qso.freedv.org".
- FULL TX CHAIN PROVEN 2026-11-29: live voice → RADE → radio; EOO callsign decoded by FreeDV; Reporter "Transmitting". Remaining before on-air: headphone picker check after PTT; radio tips in setup/help (QMX SSB Input = USB, TX level, bench overload); then TX-4 on-air contact (antenna, real power, 14.236).
- First on-air attempt 2026-11-29 late afternoon: QMX on antenna, 14.236 USB, 5 W; few distant stations on 20 m; CQs + Reporter chat got no reports. Sal not worried; on-air contact deferred (better band time / more power / FT-891 later).
- HEADPHONE PICKER BUG 2026-11-29: after a PTT over the Listening On tile wouldn't pick headphones; after an app restart the tile still didn't respond at all (iOS auto-chose the Bluetooth headset). FIX WRITTEN (not yet built): HeadphonesTile now has a VISIBLE AVRoutePickerView icon (40x40, top-right corner) instead of the near-invisible full-tile overlay (kept commented); prepareSessionForPickerBlocking now deactivates the session before setting .playAndRecord + A2DP, so iOS re-offers Bluetooth after the .multiRoute TX session. Backups CommsCards-20261129, LiveRx-20261129. VERIFIED 2026-11-29 (Sal: "Yup"): corner icon opens the picker and selects headphones before AND after a PTT over.
- Headphone picker commit requested; Sal "yes" (hash not captured).
- RADIO TIPS WRITTEN 2026-11-29 (not yet built): new RadioTipsView.swift (sections: any radio with a sound card; QMX; FT-891 + Digirig; TX audio level; bench testing with two radios; before you transmit), linked from Station > More > "Radio tips"; SetupView radio step gets a tip box (QMX SSB Input = USB; FT-891 + Digirig USB mode + 11-05 REAR; pointer to Radio tips). Backups SetupView-20261129, StationView-20261129c.
- RADIO TIPS EXPANDED 2026-11-29 (Sal: "lots of details for any settings we changed"): RadioTipsView now has detailed sections with setting / value / why: "QRP Labs QMX: settings we changed" (connection, mode, SSB Input = USB vs Auto, VOX 20/10 as found, CAT timeout, TX AGC/EQ default, power, TX level 0 dB), "QRP Labs QMX: receive" (AGC defaults table, RX filter, power-cycle tip), "Yaesu FT-891 with a Digirig" (connection, USB not DATA, 11-05 REAR, 16-01 5 W, keying behavior, ATT, processor/NR off, TX level), "FT-891 as a receiver with FreeDV on a Mac" (input gain, Hamlib, No frequency or mode changes, Speaker Level 0, Reporting off). New setting() row helper. Backup RadioTipsView-20261129. Open: Sal's final QMX VOX threshold/hold values and the exact Mac input gain he settled on are still unrecorded.
- RADIO TIPS v3 2026-11-29 (Sal): frequencies only in mode wording ("USB above 10 MHz, LSB below 10 MHz; channels near 5.3 MHz use USB"; no band names mixed in). One section per radio (QMX, FT-891 + Digirig incl. FreeDV-on-Mac rows); each setting tagged with icon + color: TX red arrow up, RX green arrow down, TX + RX blue both arrows; Key row at top. Backup RadioTipsView-20261129b.
- (Done) NEXT polish (proposed): radio tips in setup + help (QMX SSB Input = USB; TX level; bench overload: ATT, computer input gain, receiver speaker level 0 dB; FT-891 USB mode + rear audio).
- Last decoded recording (FDV_FromDecoder_20261129-160418.wav): 40 s, speech 0.3-38.9 s, 0% clipping.
- (Done) NEXT was: commit; then the missing W6SAL: (a) FT-891 ATT on (front-end overload from the TX inches away), (b) QMX SSB TX AGC/EQ off. One at a time, check FreeDV callsign box after each live over.

## Where We Stopped (pick up here) [as of 2026-11-27]
1. **Live PTT voice transmit works** (2026-11-27): hold HOLD TO TALK on COMMS, talk into the iPhone → RADE → QMX (SSB, dummy load) → FT-891 + FreeDV 2.4.1 on the Mac: Sal hears his voice.
2. **NEW observation (Sal, end of session): releasing PTT cuts off the tail end of the transmission on the receive side** before it's fully heard.
3. **EOO callsign does not arrive over the air** (FreeDV shows no W6SAL after a live over, and none on the earlier file run via the FT-891). It DOES decode in loopback (our receiver) and when FreeDV plays the iPhone's TX-0 file directly, so the callsign bits are correct.
   - Likely ONE root cause for 2 and 3: if the receiver never detects the End of Over, it loses sync and drops its buffered last bit of speech, and shows no callsign.
   - Hypotheses to test (unproven):
     a. Our end-of-over handling: endLiveTx removes the mic tap immediately (up to ~85 ms of captured mic audio lost) and never flushes the 16 kHz converter; the player's completion callback is the default ".dataConsumed" (fires when handed to hardware, not when actually played), so stopping the engine could clip the end. The 1 s silent tail should cover the EOO, but verify.
     b. Radio VOX timing: the radio may unkey too soon around the EOO, or the silent tail lets VOX drop in a way that hurts EOO detection on the far end. Try a longer tail (2 s) and/or a low-level tail instead of digital silence.
     c. Something in the SSB radio path (filters/AGC) degrades the EOO frame.
   - First diagnostic next session: press **Record** in FreeDV on the Mac during a live over, share the WAV, and check what arrives after the speech (EOO present? how long after release does the signal last?).
4. **Mic EQ for TX voice** (Sal: voice a bit flat/dull, "not critical"). No processing today: raw built-in iPhone mic → LPCNet features. (The TX route uses the iPhone's built-in mic, not the Bose.) Idea: low cut ~120 Hz + presence lift 2-3 kHz, maybe gentle AGC/compressor, like FreeDV's Mic In EQ.
5. **Headphone picker after TX tests**: once, the Listening On tile couldn't pick headphones until the app was relaunched (likely the session stuck in .multiRoute). TX-2b now awaits the RX-session restore. Verify after a PTT over.
6. Last commit Sal confirmed by hash: b0e92be (TX-1). TX-2a and TX-2b commits were requested and Sal said "yes" (hashes not captured). The "Muted" tile text change came after; run `git status` first.

## Next Steps (first step only is required)
1. Sal: `git status`, commit anything left ("Muted" tile change).
2. FreeDV Record diagnostic for the tail cut-off / missing EOO (Where We Stopped #3).
3. Then (with Sal's OK) fix the end-of-over: flush mic + converter, use .dataPlayedBack, longer tail, retest until FreeDV shows W6SAL and the last word isn't clipped.
4. Mic EQ for TX.
5. TX-3 polish: Reporter "Transmitting" check on qso.freedv.org, setup/help text for radio settings (QMX SSB Input = USB!), TX level guidance, optional "tap to toggle" PTT for long overs.
6. TX-4: first on-air two-way RADE contact (antenna, frequency check, real power).

## Phase 2 progress (2026-11-27)
- Plan: docs/Phase2-TX-Plan.md (TX-0 → TX-4, safety rules, PLT questions; "Proven on the bench" section).
- TX-0 DONE: on-device encoder (Spikes/ios-build/helpers/szc_rade_encode_file.c/.h, adapted from rade_c rade_tx_wav.c, BSD notice kept) with EOO callsign via freedv-backend rade_text (rade_text_generate_tx_string(rt, call, len, syms, rade_n_eoo_bits) + rade_tx_set_eoo_bits). Loopback: 202x real time, 97.6% sync, SNR 35 dB, W6SAL decoded. FreeDV 2.4.1 (Tools → Play File From Radio) decoded the iPhone's file: SNR 35, callsign W6SAL. Needed 1 s of silence after the EOO (receiver processes whole blocks). Commit ae2dd4e.
- TX-1 DONE: Diagnostics plays the RADE file (and a 1 kHz test tone) to the radio over USB (TxPlayback.swift: .multiRoute TX route, refuses unless every output is radio-like, resample to hardware rate stereo, TX level + soft limiter, keep screen awake, auto-stop). Both radios proven: iPhone → FT-891 → QMX/FreeDV and iPhone → QMX → FT-891/FreeDV ("loud and clear"). Commit b0e92be.
- TX-2a DONE: streaming transmitter szc_tx (Spikes/ios-build/helpers/szc_rade_tx_stream.c/.h): open(callsign), push(16 kHz floats) → 8 kHz modem floats at 0.5 scale, end() = partial frame + EOO. Diagnostics "TX streaming encoder test" (1365-sample chunks): high sync, EOO 1, W6SAL.
- TX-2b DONE (works): LiveTx.swift + PTT. Press-and-hold HOLD TO TALK (red TRANSMITTING state); first press per app session shows a "Quiet the iPhone" alert; stops receive + closes szc_rx (one RADE context), TX route, mic tap → 16 kHz → szc_tx → level/limiter → hardware rate stereo → radio, 0.3 s priming; release → szc_tx_end + 1 s tail → wait → stop → Reporter not transmitting → restore RX session → restart receive if it was on. 2-minute timeout; stops if you leave COMMS; enabled only with a valid callsign + setup license step done. Reporter tx_report "Transmitting" while keyed (not yet checked on the website).
- TX audio level setting: Station > Transmit, key "txLevelDb", -12..+10 dB, default 0. 0 dB = RADE as encoded (peak -6 dBFS); +6 = full scale; above +6 soft limiting (txSoftLimit: linear to 0.8, tanh to 1.0). 0 dB works on both radios.

## RADIO SETTINGS (bench, as of 2026-11-27)
### QRP Labs QMX mini (USB-C to iPhone)
- Mode: USB for 20 m (LSB below 10 MHz). Never Digi for RADE (Digi = single-tone FSK; it keys on a tone but RADE needs SSB).
- **Menu > SSB > Input = USB** (NOT "Auto"). This was THE fix: with Auto, the QMX never transmitted USB audio in SSB, not from the iPhone, not from Mac audio, not from FreeDV. Found by Sal 2026-11-27.
- VOX: On. Original values found: VOX threshold 20, VOX hold time 10 (units unknown). Tried threshold 5 (intermittent keying, but Input was still Auto then), threshold minimum + hold maximum. **Final values when it worked: not recorded; Sal to read them off the radio next session** and we'll note them here.
- CAT timeout: QRP Labs says to disable it when using VOX; not yet checked.
- If USB audio goes silent or the QMX acts stuck: power-cycle the QMX, then unplug/replug USB.
- Receive: AGC must stay ON (off = no audio to the computer). Default AGC values (restore if a change makes things worse):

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

- QMX USB audio: 48 kHz, 2 ch, quiet on band noise (normal). No input volume control on macOS or iOS.
- QRP Labs references: SSB beta page https://qrp-labs.com/qmxp/ssbbeta.html (VOX works with USB audio when SSB Input = USB; expects full-amplitude USB audio; PTT/CAT work in parallel with VOX); operation manual 1.04 https://qrp-labs.com/images/qmx/manuals/operation_1_04_003.pdf (VOX rise threshold = % of max, default 60%); CAT ref https://qrp-labs.com/images/qmx/manuals/cat_1_04_003.pdf ("TX;" keys the radio).

### Yaesu FT-891 + Digirig Mobile
- Mode: plain USB (not DATA) on 14.245.000 for the bench.
- 11-05 SSB MIC SELECT = REAR (audio from the Digirig); 16-01 HF SSB PWR = 5 W for the bench. REVERT both after bench work (back to MIC / normal power).
- VOX: the FT-891 VOX switch was OFF, yet it transmitted whenever the app sent audio (and only then; not stuck in TX when idle). Keying source unknown (FT-891 data/VOX-type setting or the Digirig cable). Behaves like VOX; not a blocker. Note for the docs.
- Dummy load for all TX tests.
- Mac FreeDV with the FT-891: Hamlib Yaesu FT-891 38400, CAT PTT, "Use USB/LSB instead of DIGU/DIGL", and **Rig Control "No frequency or mode changes"** (otherwise Start Modem flips the FT-891 to DATA and audio goes garbled).
- Bench checklist: docs/Phase1-Bench-Test-FT891-to-QMX.md.

### FreeDV 2.4.1 on the Mac (reference receiver)
- Mode RADEV1. For file checks: Tools → Play File From Radio.
- Turn **FDV Reporting OFF** during bench tests (otherwise it reports "W6SAL heard W6SAL" and clashes with the iPhone's W6SAL row).
- "unk" next to the callsign box = sideband label with no CAT, not a callsign.
- Callsign shows in the box at the bottom when an End of Over decodes.

### iPhone (SkipZone Comms)
- TX audio level: 0 dB (Station > Transmit) works on both radios.
- iPhone volume: keep it up when transmitting (iOS volume can scale USB output; status line shows volume %).
- Silent mode / Do Not Disturb / keyboard clicks off before transmitting (the app reminds on first PTT press).

## Decisions Made (with date)
- 2026-11-14: Name SkipZone Comms ("SkipZone Comms: FreeDV RADE", "Digital voice for HF radio", "Talk through the skip zone."). RADE only. Original icon, no FreeDV logo. Free, no ads.
- 2026-11-15: QMX primary, FT-891 + Digirig second. rade_c (BSD); own build script; vendor/ never modified.
- 2026-11-24: Real app; szc_ C prefix; bridging header only szc_*.h; iPhone + iPad, iOS 18.0; bundle com.salvatorepuccimancuso.SkipZoneComms.
- 2026-11-24: Speech muted whenever output is radio-like; radio input never wired to output.
- 2026-11-24: RADE uses SSB mode (LSB < 10 MHz, USB above; 60 m USB). Use FreeDV on the Mac as the reference before blaming our code.
- 2026-11-24: No classes (structs + free functions, serial queues, Mutex/Atomic globals).
- 2026-11-25: UI Direction A; tabs COMMS / MAP / LOG / STATION; title "SkipZone Comms".
- 2026-11-25: INCLUSIVE AUDIENCE: never write "Scout(s)", "JOTA" or "Jamboree" in the app, docs, store listing, mockups or this file.
- 2026-11-25: Calling frequencies are suggestions; users can type any frequency.
- 2026-11-25: Contact log = JSON + Codable structs; exports always UTC; ADIF MODE DIGITALVOICE / SUBMODE FREEDV, "RADE V1" in COMMENT.
- 2026-11-25: cty.dat bundled with permission from Jim Reisert AD1C (per Sal).
- 2026-11-25: Online lookup = callook.info then HamQTH (password in Keychain); names + city/state only.
- 2026-11-27: Phase 2 answers: TX timeout 2 min; built-in iPhone mic first; start with TX-0.
- 2026-11-27: GOAL: support ANY radio with a sound card (built in like the QMX, or through an interface like the Digirig). On iPhone, keying is by the radio's VOX/auto-keying (USB serial CAT/RTS isn't available to apps without MFi/DriverKit).
- 2026-11-27: Check the radio's TX audio source setting FIRST on every new radio.

## Done (earlier sessions, short)
- 2026-11-14/15: PLT blessing (Peter Marks VK3TPM); Route Probe dual-audio proof; license audit; iPhone libs.
- 2026-11-24: on-device decode; first live on-air RADE sync (QMX, 7.1815 LSB).
- 2026-11-25: two-radio receive bench test; audio trim/EQ/presets; tuning warning; waterfall; FreeDV Reporter client; EOO callsign decode (VK5KVA, VK3TPM offline, W6SAL live); Map + game mode; mockups; D1-D8 UI pass (smooth waterfall, Local/UTC + units, tabs, RX across tabs, Last heard card, frequency sheet + custom entry, headphones tile, collapsible Details/Audio, PTT placeholder, contact log + ADIF/CSV export, flags from cty.dat, callook/HamQTH lookup + callsign sheet, Hang Risk fix); first-run setup.
- 2026-11-27: Phase 2 TX-0, TX-1, TX-2a, TX-2b (see above).

## App Code Map (SkipZoneComms/SkipZoneComms/, synced folder: files here auto-compile and bundle)
- ContentView.swift (tabs, Reporter resume, background loop, setup cover); MyApp.swift.
- LiveRx.swift (receiver, audioSessionQueue + onAudioSessionQueue, session helpers incl. prepareSessionForPickerBlocking); LiveRxBackground.swift (activeLiveRx, safety mute, 10 s rx_report); LiveRxView.swift (COMMS screen + PTT orchestration: pttDown/pttUp/resumeReceiveAfterTx, timeout).
- LiveTx.swift (live transmit: startLiveTx, endLiveTx, mic tap, convertTxChunk, sendTxModem, txQueue + Atomic/Mutex globals, txTimeoutSeconds 120).
- TxPlayback.swift (TX route configureTxSessionBlocking, TX-1 file playback + test tone, resampleStereo, txSoftLimit, kTxLevelDb, level limits).
- TxTest.swift (TX-0 loopback runTxLoopbackTest, TX-2a runTxStreamTest); StreamTest.swift (stream decode; optional fileURL/outName); DecodeTest.swift; DecodeTestView.swift (Diagnostics: decode, stream, TX encoder, TX streaming, TX-1 card; keeps screen awake).
- CommsCards.swift (LastHeardCard, FrequencyTile/Sheet, HeadphonesTile ("Connected"/"Muted"), PTTState + PTTButton, helpers).
- Waterfall.swift, AudioPresets.swift, DisplayFormat.swift, Reporter.swift, StationMap.swift, MapView.swift, MapEffects.swift, Maidenhead.swift, StationView.swift (incl. Transmit section with TX audio level), SetupView.swift, ContactLog.swift, LogView.swift, LogExport.swift, CallsignCountry.swift + cty.dat, CallsignLookup.swift, CallsignInfoView.swift, Keychain.swift.
- Bridging header: szc_rade_decode_file.h, szc_rade_rx_stream.h, szc_callsign.h, szc_rade_encode_file.h, szc_rade_tx_stream.h.
- C helpers: Spikes/ios-build/helpers/ (szc_rade_decode_file, szc_rade_rx_stream, szc_callsign, szc_rade_encode_file, szc_rade_tx_stream, freedv_backend/ BSD copies, util/logging/ulog.h). Build: `zsh Spikes/ios-build/build-ios.sh` (re-run after any helper change), then Cmd+R.
- docs/: Phase0-Audio-Matrix.md, License-Audit-rade_c.md, Phase1-Bench-Test-FT891-to-QMX.md, Phase2-TX-Plan.md.

## Settings keys (UserDefaults / @AppStorage)
stationCallsign, stationGrid, stationFrequencyMHz, stationMessage, reportingOn, gridDigits; timeShowUTC, unitsMetric; inputTrimDb, speechVolumeDb, eqBassDb, eqMidDb, eqTrebleDb; commsDetailsOpen, commsAudioOpen; setupComplete, licenseMode, quietAcknowledged; callsignLookupOn, hamqthUsername (password in Keychain, account "hamqth"); txLevelDb; mapBand, mapSameFrequency; callsignGridCache.

## Licensing and Credits (for the Acknowledgements screen, still to build)
- rade_c / radae (BSD-2; rade_tx_wav.c adapted in szc_rade_encode_file.c/szc_rade_tx_stream.c), Opus/LPCNet/FARGAN (BSD), KISS FFT (BSD-3): David Rowe VK5DGR, FreeDV PLT, Peter Marks VK3TPM, Xiph.Org.
- freedv-backend rade_text + LDPC (BSD-2, Mooneer Salem K6AQ). Don't copy freedv-backend SocketIoClient.cpp (GPL/LGPL).
- cty.dat: Jim Reisert AD1C, used with permission. HamQTH ("Data provided by HamQTH.com"), callook.info (FCC data).
- Lee BX4ACP's RADE_decode (LGPL): nothing copied.

## FreeDV Reporter protocol (short)
wss://qso.freedv.org/socket.io/?EIO=4&transport=websocket; "40{auth}" with role report, callsign, grid_square, version "SkipZone Comms 0.1", rx_only, os, protocol_version 2; client events freq_change, tx_report {mode, transmitting}, message_update, rx_report; server events new_connection, remove_connection, tx_report, rx_report, freq_change, message_update, bulk_update. One row per callsign.

## Environment
- Mac: Apple Silicon MacBook Pro, Xcode 27.2, iPhoneOS 27.2 SDK, FreeDV 2.4.1. iPhone 16 Pro Max "W6SAL" (iOS 27.0.1); iPad.
- Radios: QMX mini, FT-891 + Digirig Mobile, dummy load. Headphones: AirPods Pro, Bose NC 700.
- Repo: ~/Documents/Personal/Sal/programming/SkipZoneComms (main, iCloud-synced). git says "upstream is gone" (old remote branch); harmless locally; GitHub setup is an open question.

## Open Questions (who said what)
- Tail cut-off on PTT release + missing EOO callsign over the air (Where We Stopped #2/#3).
- QMX final VOX threshold/hold values and CAT timeout (Sal to read off the radio).
- FT-891 keys with its VOX switch off: what's keying it?
- Does qso.freedv.org show "Transmitting" during a PTT over?
- HamQTH setup in onboarding or only in Station? (asked 2026-11-25, unanswered)
- Reporter RX callsign "--"; FARGAN re-warm between overs.
- Lee BX4ACP; Peter's iPhone dead ends; domain/trademark; repo out of iCloud; GitHub; Xcode recommended settings; Acknowledgements screen.

## Gotchas Learned
- Bench overload: two radios inches apart on a dummy load can overload the receiver's front end and the computer input. Symptoms: clipped/smeared waterfall, missing EOO callsign, clipped tail. Fix: receiver ATT on, computer input gain down (Digirig was +8 dB), FreeDV Speaker Level at 0 dB. (2026-11-29)
- RADE + EQ: don't EQ the mic for "crispness"; the neural vocoder rebuilds the voice and EQ changes who you sound like. Clean, leveled, natural speech only. (2026-11-29)
- QMX SSB transmit from USB audio: Menu > SSB > Input = USB, NOT Auto. Check the radio's TX audio source first on any new radio.
- iOS: Cmd+B only builds; Cmd+R installs and relaunches on the iPhone.
- A locked screen suspends the app and cuts off audio; keep the screen awake anywhere we transmit or test.
- RADE receivers need audio AFTER the End of Over (whole-block processing): send ~1 s of tail.
- Member import visibility: every new Swift file imports each module it uses (AVFAudio, UIKit, CoreGraphics, AVKit, Synchronization...).
- Swift exclusivity: don't read and write the same optional var in one statement. Avoid `if let (a, b) = try? await ...`.
- AVAudioConverter streaming: pointer flag + .noDataNow (see LiveRx/LiveTx).
- Backups: cp -n and check the name is free.
- Web fetch is OFF in this workspace: Sal downloads files (curl). WebSearch works.
- iCloud "dataless" files can block the sandbox; Sal runs builds and git.
- Large frequency offsets make RADE lock on shifted carriers: match radios exactly.
- FreeDV Start Modem with Hamlib can flip the FT-891 to DATA: use "No frequency or mode changes".
- After TX tests, if the headphone picker won't offer Bluetooth: relaunch the app and reconnect the headphones.

## Related Project: JS8 Mobile / SkipJS8
- ~/programming/js8-mobile (not mounted in this workspace). QMX in Digi mode keys on audio automatically; SkipJS8 TX level ~90 (full amplitude). Lessons: one serial audio queue; TX stereo at hardware rate; repos out of iCloud.
