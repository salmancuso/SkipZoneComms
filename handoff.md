# SkipZone Comms handoff.md
Session: 2
Date: 2026-11-24 (rewrite 3 of session 2)
Phase: 0 (Feasibility) DONE 2026-11-24; Phase 1 (Receive) next
Prompts since last update: 0 of 4

## Update Rule (read first)
- Claude reads this file FIRST at the start of every chat.
- Claude counts Sal's prompts. After every 4th prompt, Claude rewrites this whole file (never a partial diff), resets the counter to 0, and says "handoff.md updated" in one line.
- Also update on "wrap up" or at the natural end of a session, even if the count is under 4.
- Each rewrite bumps the Date. Bump the Session number only when a new chat starts.
- Move finished items to "Done" with the date. If something looks stale or contradictory, flag it under Open Questions; do not guess.
- This file wins over other notes unless Sal says otherwise.

## Where We Stopped (pick up here)
- PHASE 0 DONE (2026-11-24): the real app decoded off-air RADE on the iPhone at 63.2x real time; Sal confirmed by ear ("sounded like SSB digital voice... British accent... understood it just fine... a bit robotic, no different than C4FM").
- Housekeeping in progress: .gitignore written (incl. the two PDFs); nested .git folders removed by Sal (SkipZoneComms/.git, Spikes/RouteProbe/.git). git status showed everything untracked: the main repo has NO commits yet.
- NEXT: Sal runs the first commit (git add -A; git commit). Then Phase 1 design.

## Current Goal
Make the first commit (Phase 0 milestone), then design Phase 1: live RADE decode from the QMX over USB with speech to AirPods.

## Headline Results
### Dual audio path (Phase 0 top risk): RESOLVED for QMX + AirPods, 2026-11-15
iPhone 16 Pro Max (iOS 27.0.1), QRP Labs QMX over USB-C, AirPods Pro:
- TX: AVAudioSession .multiRoute, preferred input = built-in mic → IN iPhone mic / OUT QMX. QMX keys via VOX at 0.9 amplitude. No tone leak to the speaker.
- RX: .playAndRecord + .allowBluetoothA2DP, preferred input = radio → IN QMX / OUT AirPods, ONLY when the user picks the AirPods by hand in AVRoutePickerView. Live-band level about -47 dBFS.
- PTT switching (half duplex): about 0.1 to 0.25 s per route change; AirPods kept 6/6 overs; QMX keyed 6/6. PTT-A to-TX ~156 ms / to-RX ~210 ms; PTT-B to-TX ~118 ms / to-RX ~232 ms. A vs B deferred.
- Ruled out: radio IN + iPhone speaker OUT; radio IN + AirPods chosen automatically; TX in plain playAndRecord.
### On-device RADE decode: WORKS, 2026-11-24
- RADE V1, offair_8k.wav (60 s): 0.9 s wall time (63.2x real time), sync 92.4% of symbols, SNR 28.3 dB, 2 EOO frames, 55.0 s speech out (matches the Mac decode exactly). Debug app build; C libs are -O3 regardless.
- By ear (Sal): clear, intelligible, slightly robotic like other digital voice modes (C4FM).
- CPU is a non-issue for live receive (about 1.6% of real time, back of the napkin).

## Decisions Made (with date)
- 2026-11-14: App name SkipZone Comms. App Store name "SkipZone Comms: FreeDV RADE", subtitle "Digital voice for HF radio", tagline "Talk through the skip zone."
- 2026-11-14: RADE only, no codec2 legacy modes (PLT agreed).
- 2026-11-14: Original icon; no FreeDV logo (PLT request).
- 2026-11-14: Free, no ads, no subscription.
- 2026-11-14: handoff.md rewritten after every 4th prompt, plus at "wrap up".
- 2026-11-15: Primary test rig is the QRP Labs QMX (one USB-C cable, VOX keying). FT-891 + Digirig is the second rig.
- 2026-11-15: RADE library = freedv/rade_c (official, BSD, V1 + V2).
- 2026-11-15: iOS build approach = our own script (Spikes/ios-build/build-ios.sh) producing static libraries; vendor/ is never modified.
- 2026-11-24: Skip the RADE Probe; build the real app with decode-a-WAV as feature #1.
- 2026-11-24: Our C code uses the szc_ prefix and exposes only plain C types to Swift. Bridging header includes only szc_*.h.
- 2026-11-24: Real app at SkipZoneComms/ (project SkipZoneComms.xcodeproj, target SkipZoneComms, bundle com.salvatorepuccimancuso.SkipZoneComms). iPhone/iPad only, minimum iOS 18.0.
- 2026-11-24: Repo stays in iCloud Documents for now; move later.
- 2026-11-24: Skip Xcode's "Update to recommended settings" for now; review later.
- 2026-11-24: Playback safety rule in code: refuse to play speech when the output port is .headphones/.usbAudio/.lineOut (radios appear as wired headsets; speech could key VOX).
- 2026-11-24: Git keeps out: vendor/, Spikes/ios-build/work/ and out/, xcuserdata/, .DS_Store, *.keys, "FreeDV for iPhone and iPad.pdf" (private email thread), USER_MANUAL.pdf (FreeDV's manual). The PDFs stay in the folder for reference.

## Status
- Done (2026-11-14): PLT blessing (Peter Marks VK3TPM); repo + handoff.md; studied Lee's RADE_decode (read only); risk ranking; asked Peter which audio approaches he ruled out.
- Done (2026-11-15): Route Probe v1-v3 and runs 1-4; audio matrix; Peter results doc drafted; rade_c license audit (all BSD); cloned rade_c @ 77980d6; Mac decode confirmed by ear; iPhone libraries built.
- Done (2026-11-24):
  - szc_rade_decode_file.c/.h helper (adapted from rade_c rade_rx_wav.c, BSD header kept), built into librade.a.
  - Real Xcode project created; target settings set in project.xcproj (backup SkipZoneComms/project-20261124.xcproj.bak).
  - App files: bridging header, DecodeTest.swift, DecodeTestView.swift, ContentView.swift (1 line), offair_8k.wav.
  - Build Succeeded; on-device decode 63.2x real time; Sal confirmed speech by ear. PHASE 0 DONE.
  - .gitignore written; nested .git folders in SkipZoneComms/ and Spikes/RouteProbe/ removed (by Sal).
- In progress: first commit.
- Blocked: reusing any of Lee's Swift code (needs his OK and a license answer).

## Environment
- Mac: Apple Silicon MacBook Pro, Xcode 27.2, AppleClang 21, iPhoneOS 27.2 SDK, Homebrew cmake 4.5.0, autoconf 2.73, automake 1.20, libtool 2.6.2 (glibtool/glibtoolize), sox 14.4.2.
- Test devices: iPhone 16 Pro Max "W6SAL" (iOS 27.0.1, iPhone17,2); Sal's iPad (iOS 27.0.1, DriverKit-capable, likely M-series).
- Radios: QRP Labs QMX ("QMX Transceiver"): Digi mode, VOX on in the Digi menu, Standard audio mode, TX level 85-90%, iPhone volume up. FT-891 + Digirig Mobile. Dummy load for TX tests; antenna only for receive tests.
- Headphones: AirPods Pro (Bluetooth A2DP).
- Signing: team SALVATORE PUCCI MANCUSO (DEVELOPMENT_TEAM AR5FW4UAS7); bundle prefix com.salvatorepuccimancuso.
- Repo: ~/Documents/Personal/Sal/programming/SkipZoneComms (branch main, no commits yet as of 2026-11-24). Documents is iCloud-synced (see Gotchas).

## Files and Code Map
- handoff.md: this file. .gitignore: see Decisions 2026-11-24.
- SkipZoneComms/SkipZoneComms.xcodeproj/project.xcproj: the real app project (Xcode 27 text format). Backup: SkipZoneComms/project-20261124.xcproj.bak.
- SkipZoneComms/SkipZoneComms/ (synced folder; files dropped in join the target):
  - MyApp.swift: @main app entry (Xcode template).
  - ContentView.swift: shows DecodeTestView().
  - DecodeTestView.swift: decode test screen (Decode button, results card, Play button, status line).
  - DecodeTest.swift: DecodeReport struct (nonisolated, Sendable), decodeBundledTestWav(), decodeErrorText(), speechOutputCheck().
  - SkipZoneComms-Bridging-Header.h: #include "szc_rade_decode_file.h" only.
  - offair_8k.wav: 60 s off-air RADE test clip (8 kHz mono 16-bit, from rade_c's FDV_offair.wav, BSD repo).
- Spikes/ios-build/build-ios.sh: builds iPhone libraries. work/ = scratch, out/ = libopus.a, librade.a, include/ (both git-ignored). helpers/ = our C files, auto-built into librade.a (tracked).
- Spikes/RouteProbeApp.swift + Spikes/RouteProbe/: Route Probe v3. Spikes/backup/, Spikes/logs/.
- vendor/rade_c (freedv/rade_c @ 77980d6, own .git; git-ignored). vendor/radae_nopy (moved notice).
- docs/Phase0-Audio-Matrix.md, docs/License-Audit-rade_c.md.
- FreeDV for iPhone and iPad.pdf, USER_MANUAL.pdf: local only (git-ignored). USER_MANUAL.pdf not reviewed yet.
- Claude doc for Peter: "SkipZone Comms: iPhone Audio Path Results" https://claude.ai/artifact/HwFuYoSbmoEvA6xhoTtrAd (draft; could add the on-device decode result).

## Open Questions (who said what)
- Peter results doc: send to Peter alone, or cc David, Mooneer, Walter? Add the 63x on-device decode result?
- Which audio approaches did Peter's iPhone attempt rule out? (Asked 2026-11-14; awaiting reply.)
- On-air callsign (EOO text): the test clip has 2 EOO frames, so callsign bits exist; can't turn them into text yet. rade_c's test uses a simple 7-bit ASCII scheme that is probably NOT FreeDV GUI's on-air format (hypothesis). FreeDV GUI's rade_text reportedly uses LGPL-2.1 codec2 parts. Ask David/Peter for a BSD version or a written spec.
- Will Lee BX4ACP collaborate, or permit reuse under a compatible license?
- iCloud duplicate folders "Spikes/ios-build/work/opus 2" (git-ignored), "vendor/rade_c/build/build_opus-prefix 2", "vendor/rade_c/build/src 2": likely sync conflict copies; check before deleting.
- Hand-picked AirPods surviving app relaunch and radio unplug/replug? Wired headphones via USB-C hub? iPhone earpiece? (Wired headphones are currently blocked by speechOutputCheck; refine later.)
- FT-891 + Digirig keyed by Data VOX from the iPhone?
- VOX attack clipping the start of a RADE over; VOX hang tail after EOO. (Hypothesis.)
- RADE through the QMX's polar (EER) SSB on air? Verify.
- Domain and trademark clear for "SkipZone Comms"? (Sal: registrar, USPTO, App Store Connect.)
- What does Xcode's "Update to recommended settings" want to change? (Review before accepting.)
- Push the repo to GitHub (private)? Not discussed yet.
- Any new iOS 27 routing API? Unverified third-party mention.

## Next Steps (first step only is required)
1. Sal runs the first commit from the repo root: `git add -A`, `git status --short` (check the PDFs and vendor/ are NOT listed), `git commit -m "Phase 0 complete: on-device RADE decode at 63x real time"`.
2. Phase 1 design (propose before coding, get Sal's OK): streaming C helper (szc_rx_open / szc_rx_push 8 kHz samples / pull 16 kHz speech + sync/SNR/freq offset/EOO), AVAudioEngine input from the radio resampled to 8 kHz, speech out to AirPods (RX route from the audio matrix), status display. Waterfall and FreeDV Reporter after that. One serial audio queue (JS8 lesson).
3. Update Peter's results doc with the on-device decode; send after the cc decision.
4. Consider moving the repo out of iCloud Documents.

## Related Project: JS8 Mobile / SkipJS8 (Sal's other iPhone ham app)
- JS8Call for iPhone (repo ~/programming/js8-mobile), rebranding to SkipJS8 on the MIT JS8Core engine.
- Proven on air 2026-10-15 with the QMX over USB-C (VOX, no CAT); also worked with FT-891 + Digirig.
- Lessons to reuse: run every AVAudioSession/engine call on one serial audioQueue (fixed "Hang Risk" warnings); render TX in stereo at the hardware sample rate; uploaded files arrive read-only (chmod u+w); keep git repos out of iCloud-synced folders.

## Gotchas Learned
- Xcode 27 "New Project" opens "Untitled Project" with a MyApp target on My Mac (no template dialog). Name/location are set on first Cmd+S; the target takes the saved name. Xcode ALSO silently creates a nested .git with an initial commit (no checkbox shown); delete it.
- Xcode 27's new project is multiplatform (macosx, xros; device family 1,2,7); trim to iphoneos/iphonesimulator and 1,2.
- Xcode 27 saves projects as project.xcproj (readable text); Info keys are INFOPLIST_KEY_* build settings, so Claude can set them directly (Xcode reloads).
- Xcode 27 default isolation is MainActor (SWIFT_DEFAULT_ACTOR_ISOLATION) with approachable concurrency: background work needs `nonisolated` functions/structs and Task.detached. This compiled fine in Swift 5 language mode.
- Xcode 27's Info tab says "Custom macOS Application Target Properties" even for iOS-only targets; ignore it.
- Opening a lone .swift file in Xcode makes it a Mac file. Always work inside an iOS App project.
- Xcode wireless debugging works, so the radio can stay in the iPhone's only USB-C port.
- Swift 6 needs an explicit `import Combine` for `.receive(on:)`. `Array.append` takes one element.
- Simulators can't see USB audio devices; our static libs are device-only too.
- iOS 27 reports both the Digirig and the QMX as a WIRED HEADSET (.headsetMic in, .headphones out). Never match on .usbAudio alone.
- setPreferredInput can return OK while iOS silently keeps another input. Always read currentRoute back.
- Apple's route picker only lists Bluetooth outputs when the session allows them (.allowBluetoothA2DP). Set it at launch.
- With a radio plugged in, AirPods only take the output if the user picks them in the route picker.
- QMX VOX ignores -12 dBFS (0.25); it keys at -0.9 dBFS (0.9) with TX level 85-90%.
- While the QMX transmits, its USB receive audio goes to about -120 dBFS: a free "radio really keyed" detector.
- With no radio attached, multiRoute falls back to the loudspeaker. Check the route before sending modem audio; never feed received audio back into the radio.
- A closed band reads about -85 dBFS from the QMX; a live 40 m band about -47 dBFS.
- multiRoute: built-in speaker allowed only when no USB/HDMI/LineOut output is connected; input limited to one port.
- rade_c macOS build needs `brew install cmake autoconf automake libtool sox`; put /opt/homebrew/opt/libtool/libexec/gnubin on PATH. Opus configure downloads a 175 MB model file.
- On macOS, `cp -Rp` fails on libtool's .libs symlinks; use rsync with excludes.
- With `set -o pipefail`, `otool | grep -m1` can end a script early; add `|| true`.
- rade_c's rade_rx_wav takes an 8 kHz real-valued WAV; resample first (sox in.wav -r 8000 -c 1 out.wav).
- rade_api.h pulls in Opus internals. Never include it from the Swift bridging header; Swift only sees szc_*.h.
- Static libraries only link the object files the app actually calls, so -lrade -lopus with no calls yet still builds clean.
- iCloud "dataless" files: Claude's Linux sandbox gets "Resource deadlock avoided" on files iCloud has evicted. Claude's Read/Grep tools on the Mac side still work; Claude can't compile-check C while the repo is in iCloud.
- Claude's sandbox can't run git in this repo (root .git not readable there); Sal runs git commands.
- Web fetch is disabled in this Cowork workspace; Sal clones repos on his Mac so Claude can read them in vendor/.
