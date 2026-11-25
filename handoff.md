# SkipZone Comms handoff.md
Session: 2
Date: 2026-11-24 (rewrite 4 of session 2)
Phase: 1 (Receive), step 2 of 3 in test
Prompts since last update: 0 of 4

## Update Rule (read first)
- Claude reads this file FIRST at the start of every chat.
- Claude counts Sal's prompts. After every 4th prompt, Claude rewrites this whole file (never a partial diff), resets the counter to 0, and says "handoff.md updated" in one line.
- Also update on "wrap up" or at the natural end of a session, even if the count is under 4.
- Each rewrite bumps the Date. Bump the Session number only when a new chat starts.
- Move finished items to "Done" with the date. If something looks stale or contradictory, flag it under Open Questions; do not guess.
- This file wins over other notes unless Sal says otherwise.

## Where We Stopped (pick up here)
- Phase 0 DONE and committed (b359ba9, 38 files, "Phase 0 complete: on-device RADE decode at 63x real time").
- Phase 1 plan (Sal OK'd): (1) streaming C helper → (2) simulated live test (WAV in 20 ms chunks) → (3) real radio via AVAudioEngine → AirPods.
- Step 1 DONE: szc_rade_rx_stream.c/.h written; build-ios.sh rebuilt clean (Sal confirmed).
- Step 2 CODE WRITTEN, NOT YET RUN: bridging header +1 line, new StreamTest.swift, DecodeTestView.swift gained an orange "Stream test (20 ms chunks)" button + card (and a ScrollView wrapper). Backups in SkipZoneComms/backup/.
- NEXT: Sal builds and runs on W6SAL (radio unplugged), taps Stream test, compares with the Decode card. Pass = speech ≈ 55.0 s (maybe ~0.1 s less), sync ≈ 92%, SNR ≈ 28 dB, 2 EOO, 0 dropped, sounds the same.

## Current Goal
Prove the streaming receiver matches the file decoder (step 2), then wire the QMX live (step 3). Phase 1 exit: decode an on-air RADE signal (QMX on 40 m) or a KiwiSDR recording.

## Headline Results
### Dual audio path (Phase 0 top risk): RESOLVED for QMX + AirPods, 2026-11-15
iPhone 16 Pro Max (iOS 27.0.1), QRP Labs QMX over USB-C, AirPods Pro:
- TX: AVAudioSession .multiRoute, preferred input = built-in mic → IN iPhone mic / OUT QMX. QMX keys via VOX at 0.9 amplitude.
- RX: .playAndRecord + .allowBluetoothA2DP, preferred input = radio → IN QMX / OUT AirPods, ONLY when the user picks the AirPods by hand in AVRoutePickerView. Live-band level about -47 dBFS.
- PTT switching: about 0.1 to 0.25 s per route change; AirPods kept 6/6; QMX keyed 6/6. PTT-A vs PTT-B deferred.
- Ruled out: radio IN + iPhone speaker OUT; radio IN + AirPods chosen automatically; TX in plain playAndRecord.
### On-device RADE decode (file): WORKS, 2026-11-24
- RADE V1, offair_8k.wav (60 s): 0.9 s (63.2x real time), sync 92.4%, SNR 28.3 dB, 2 EOO frames, 55.0 s speech (matches the Mac decode). Sal by ear: clear, slightly robotic like C4FM.

## Decisions Made (with date)
- 2026-11-14: App name SkipZone Comms. App Store name "SkipZone Comms: FreeDV RADE", subtitle "Digital voice for HF radio", tagline "Talk through the skip zone."
- 2026-11-14: RADE only, no codec2 legacy modes (PLT agreed). Original icon; no FreeDV logo. Free, no ads, no subscription.
- 2026-11-14: handoff.md rewritten after every 4th prompt, plus at "wrap up".
- 2026-11-15: Primary test rig QMX (USB-C, VOX). Second rig FT-891 + Digirig.
- 2026-11-15: RADE library = freedv/rade_c (BSD, V1 + V2). Own build script; vendor/ never modified.
- 2026-11-24: Skip the RADE Probe; real app with decode-a-WAV as feature #1.
- 2026-11-24: C code uses the szc_ prefix, plain C types only toward Swift; bridging header includes only szc_*.h.
- 2026-11-24: Real app at SkipZoneComms/ (bundle com.salvatorepuccimancuso.SkipZoneComms), iPhone/iPad only, iOS 18.0.
- 2026-11-24: Repo stays in iCloud Documents for now. Skip Xcode's "Update to recommended settings" for now.
- 2026-11-24: Playback safety rule: refuse to play speech when output is .headphones/.usbAudio/.lineOut (radios look like wired headsets).
- 2026-11-24: Git ignores vendor/, Spikes/ios-build/work+out, xcuserdata/, .DS_Store, *.keys, and the two reference PDFs.
- 2026-11-24: Phase 1 in three tested steps (stream helper → simulated live → real radio).
- 2026-11-24: Streaming receiver input scale = AVAudio float x 4.0 (same as rade_rx_wav's int16 x 2/16384, the real-signal scale RadeAPIUse.md calls hardware-validated). V1 has no input AGC.
- 2026-11-24: Backups of edited app files go in SkipZoneComms/backup/ (outside the synced target folder, so they don't compile).

## Status
- Done (2026-11-14): PLT blessing; repo + handoff.md; studied Lee's RADE_decode (read only); asked Peter which audio approaches he ruled out.
- Done (2026-11-15): Route Probe v1-v3 + runs 1-4; audio matrix; Peter results doc drafted; rade_c license audit (all BSD); Mac decode by ear; iPhone libraries built.
- Done (2026-11-24):
  - szc_rade_decode_file.c/.h (whole-file decoder) built into librade.a.
  - Real Xcode project created + configured; decode test screen; on-device decode 63.2x; Sal by-ear OK. PHASE 0 DONE.
  - .gitignore; nested .git folders removed; first commit b359ba9.
  - Phase 1 step 1: szc_rade_rx_stream.c/.h written; libraries rebuilt clean.
  - Phase 1 step 2 code: StreamTest.swift + view changes + bridging header line.
- In progress: Phase 1 step 2 run on device.
- Blocked: reusing any of Lee's Swift code (needs his OK and a license answer).

## Environment
- Mac: Apple Silicon MacBook Pro, Xcode 27.2, AppleClang 21, iPhoneOS 27.2 SDK, Homebrew cmake 4.5.0, autoconf 2.73, automake 1.20, libtool 2.6.2, sox 14.4.2.
- Test devices: iPhone 16 Pro Max "W6SAL" (iOS 27.0.1); Sal's iPad (iOS 27.0.1).
- Radios: QMX ("QMX Transceiver"): Digi mode, VOX on, Standard audio, TX level 85-90%. FT-891 + Digirig Mobile. Dummy load for TX; antenna for RX only.
- Headphones: AirPods Pro (A2DP).
- Signing: team SALVATORE PUCCI MANCUSO (AR5FW4UAS7); bundle prefix com.salvatorepuccimancuso.
- Repo: ~/Documents/Personal/Sal/programming/SkipZoneComms (branch main; HEAD b359ba9). iCloud-synced.

## Files and Code Map
- handoff.md; .gitignore.
- SkipZoneComms/SkipZoneComms.xcodeproj/project.xcproj (backup SkipZoneComms/project-20261124.xcproj.bak).
- SkipZoneComms/backup/: DecodeTestView-20261124.swift, SkipZoneComms-Bridging-Header-20261124.h (pre-step-2 copies).
- SkipZoneComms/SkipZoneComms/ (synced folder; files dropped in join the target):
  - MyApp.swift (@main), ContentView.swift (shows DecodeTestView).
  - DecodeTestView.swift: Decode button + card; ADDED stream test button + card, startStreamTest(), streamResultsView(); body wrapped in ScrollView. Shared playSpeech(path:) with the radio safety check.
  - DecodeTest.swift: DecodeReport, decodeBundledTestWav(), decodeErrorText(), speechOutputCheck().
  - StreamTest.swift: StreamReport, streamBundledTestWav(chunk:) (AVAudioFile → floats → szc_rx_push in 160-sample chunks → tmp/streamed_offair_16k.wav).
  - SkipZoneComms-Bridging-Header.h: szc_rade_decode_file.h + szc_rade_rx_stream.h.
  - offair_8k.wav: 60 s off-air RADE clip.
- Spikes/ios-build/helpers/:
  - szc_rade_decode_file.c/.h: szc_rade_decode_wav(in, out, use_v2, &result).
  - szc_rade_rx_stream.c/.h: opaque szc_rx; szc_rx_open(use_v2), szc_rx_close, szc_rx_speech_cap(rx, n_in), szc_rx_push(rx, in_8k, n, speech_16k, cap, &status) (input FIFO to rade_nin, FARGAN 5-frame warm-up once, float speech out, status = sync/SNR/foff/eoo/dropped + totals), szc_rx_last_eoo_bits, szc_write_speech_wav. One handle, one thread; one receiver open at a time (rade_c single context).
- Spikes/ios-build/build-ios.sh (auto-builds helpers/*.c into librade.a; copies helpers/*.h to out/include).
- Spikes/RouteProbe*, Spikes/backup/, Spikes/logs/; docs/Phase0-Audio-Matrix.md, docs/License-Audit-rade_c.md.
- vendor/rade_c (@ 77980d6; RadeAPIUse.md documents the C API), vendor/radae_nopy. Git-ignored.
- Local-only PDFs: "FreeDV for iPhone and iPad.pdf", USER_MANUAL.pdf.
- Claude doc for Peter: https://claude.ai/artifact/HwFuYoSbmoEvA6xhoTtrAd (draft).

## Open Questions (who said what)
- Stream test results vs file decode? (Run pending.)
- FARGAN re-warm between overs: the streaming helper warms FARGAN once at open (same as rade_rx_wav). Whether FreeDV GUI re-inits FARGAN on each new sync is unverified (hypothesis); revisit if the start of later overs sounds wrong.
- Real-radio input level: x4.0 scale assumes the QMX's USB audio level is similar to the recording; live band was about -47 dBFS. V1 has no AGC. May need a gain control or level meter (hypothesis until tested).
- Peter results doc: cc list? Add the 63x result?
- Which audio approaches did Peter's iPhone attempt rule out? (Awaiting reply.)
- On-air callsign (EOO text): bits are now saved per over (szc_rx_last_eoo_bits) but the text format is unknown; ask David/Peter for a BSD version or spec of rade_text.
- Lee BX4ACP collaboration / license?
- iCloud duplicate folders ("opus 2", "build_opus-prefix 2", "src 2"): check before deleting.
- AirPods pick surviving relaunch/unplug? Wired headphones (blocked by speechOutputCheck today)?
- FT-891 + Digirig Data VOX? VOX attack/hang vs RADE overs? RADE through QMX polar SSB?
- Domain/trademark for "SkipZone Comms"? GitHub (private) push? Xcode "recommended settings" contents?

## Next Steps (first step only is required)
1. Sal: Cmd+R on W6SAL (radio unplugged), tap "Stream test (20 ms chunks)", report the card (chunks, ms per chunk, speed, sync %, SNR, EOO, speech out, dropped) and play it.
2. If it matches: commit ("Phase 1 step 2: streaming receiver matches file decode"), then propose step 3 design (AVAudioEngine input tap on the QMX at the hardware rate → AVAudioConverter to 8 kHz mono → szc_rx_push on one serial audio queue → AVAudioPlayerNode at 16 kHz → AirPods; status line with sync/SNR; route checks from the audio matrix). Ask OK before coding.
3. Then Phase 1 extras: waterfall, SNR meter, FreeDV Reporter RX reporting.

## Related Project: JS8 Mobile / SkipJS8
- JS8Call for iPhone (~/programming/js8-mobile), rebranding to SkipJS8 on MIT JS8Core. On air 2026-10-15 with the QMX over USB-C (VOX).
- Lessons: one serial audioQueue for every AVAudioSession/engine call; render TX in stereo at the hardware sample rate; uploaded files arrive read-only; keep git repos out of iCloud.

## Gotchas Learned
- Xcode 27 "New Project" opens "Untitled Project" (MyApp target on My Mac); Cmd+S names it. It also silently creates a nested .git with an initial commit; delete it.
- Xcode 27 new projects are multiplatform; trim to iphoneos/iphonesimulator and device family 1,2.
- Xcode 27 project.xcproj is readable text; INFOPLIST_KEY_* build settings can be edited directly.
- Xcode 27 default isolation is MainActor: background work needs `nonisolated` funcs/structs + Task.detached (works in Swift 5 language mode).
- Files placed in the synced app folder compile automatically, so keep .swift backups OUTSIDE it (SkipZoneComms/backup/).
- Opening a lone .swift file in Xcode makes it a Mac file. Work inside the iOS project.
- Xcode wireless debugging works, so the radio can stay in the iPhone's USB-C port.
- Swift 6 needs `import Combine` for `.receive(on:)`.
- Simulators can't see USB audio; our static libs are device-only.
- Radios (Digirig, QMX) appear as WIRED HEADSET (.headsetMic/.headphones). Never match on .usbAudio alone.
- setPreferredInput can succeed and be ignored; always read currentRoute back.
- Route picker lists Bluetooth only with .allowBluetoothA2DP set; with a radio plugged in, AirPods win only when picked by hand.
- QMX VOX keys at -0.9 dBFS (0.9), ignores -12 dBFS. While transmitting its USB RX audio drops to about -120 dBFS.
- No radio + multiRoute = loudspeaker. Check route before modem audio; never feed RX audio into the radio.
- Closed band about -85 dBFS from the QMX; live 40 m about -47 dBFS.
- multiRoute: speaker only when no USB/HDMI/LineOut output; one input port.
- rade_c macOS build: brew cmake autoconf automake libtool sox; libtool gnubin on PATH; Opus downloads a 175 MB model.
- macOS `cp -Rp` fails on libtool .libs symlinks (use rsync). pipefail + `otool | grep -m1` needs `|| true`.
- rade_rx_wav needs 8 kHz real WAV. rade_api.h pulls Opus internals: never in the bridging header.
- Static libs only link what's called, so -lrade -lopus builds clean before use.
- rade_c = single RADE context; the file decoder and the streaming receiver each open their own, so don't run both at once (the UI disables both buttons while either runs).
- iCloud "dataless" files give "Resource deadlock avoided" in Claude's sandbox; Claude's Read/Grep still work. Claude can't compile-check C or run git here; Sal runs builds and git.
- Web fetch disabled in this workspace; Sal clones repos to vendor/ for Claude to read.
