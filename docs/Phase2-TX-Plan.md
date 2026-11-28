# SkipZone Comms: Phase 2 (Transmit) Plan

Owner: Sal Mancuso, W6SAL. Drafted 2026-11-27 by Claude.
Status: DRAFT for Sal's review. No TX code written yet.

Sal, keep me honest on anything here that doesn't match what you've seen on the bench.

---

## 1. Goal and exit criteria

Goal: press and hold the PTT button on COMMS, talk into the iPhone, and have a RADE V1 signal go out of the radio, with our callsign sent at the end of each over and "Transmitting" shown on qso.freedv.org.

Phase 2 is done when:
1. A dummy-load bench test passes: iPhone → QMX (TX, 5 W or less, dummy load) → FT-891 (RX) → FreeDV 2.4.1 on the Mac decodes the speech and shows "W6SAL" from the End of Over.
2. A two-way on-air RADE contact is made from the iPhone.
3. The FreeDV Reporter row shows Transmitting while keyed.

## 2. What we already know (proven or measured)

| Fact | Source |
| --- | --- |
| TX audio route works: `.multiRoute`, preferred input = iPhone built-in mic → OUT to the radio; no speaker leak; also works with the Digirig | Route Probe TX3, docs/Phase0-Audio-Matrix.md (tested in QMX **Digi** mode) |
| `.playAndRecord` with "mic in, radio out" FAILS (iOS ignores the preferred input) | Route Probe TX1/TX2 |
| Switching between the RX route and the TX route takes about 0.1 to 0.25 s each way | Phase 0 audio matrix |
| QMX VOX ignores -12 dBFS and keys at about -1 dBFS (Digi mode, TX level 85-90%) | Phase 0 audio matrix |
| QMX SSB transmit audio must come from USB: Menu > SSB > Input = USB | FreeDV "Getting Started: QMX" page |
| rade_c TX API (BSD): `rade_n_tx_out`, `rade_n_features_in_out`, `rade_tx(r, tx_out, features_in)`, `rade_n_eoo_bits`, `rade_tx_set_eoo_bits` (V1, ±1.0 floats), `rade_n_tx_eoo_out`, `rade_tx_eoo` | vendor/rade_c/src/rade_api.h |
| TX scaling: nominal IQ 1.0 → int16 16384 (6 dB headroom); send the real part for an SSB radio | rade_api.h, RadeAPIUse.md |
| Speech → features is the caller's job (LPCNet/FARGAN feature extraction, 16 kHz speech); `rade_tx_wav.c` shows the full pipeline | RadeAPIUse.md, vendor/rade_c/src/rade_tx_wav.c |
| EOO callsign encoder: `rade_text_generate_tx_string` in freedv-backend rade_text (BSD, already compiled into librade.a for RX) | freedv-backend src/pipeline/rade_text.h |
| Reporter: `reporterSetTransmitting` already exists in Reporter.swift (sends tx_report {mode, transmitting}) | Reporter.swift |

## 2b. Proven on the bench 2026-11-27

- TX-0: iPhone RADE encoder + EOO callsign decoded by our receiver AND by FreeDV 2.4.1 (W6SAL).
- TX-1: iPhone → Digirig → FT-891 (USB mode, dummy load): FreeDV on the Mac (via QMX) decoded the whole file, SNR 22 dB.
- TX-1: iPhone → QMX (SSB, USB mode) keys and transmits at TX level 0 dB once **QMX Menu > SSB > Input = USB** (NOT "Auto"; Auto never keyed, even from FreeDV on the Mac).
- Lesson: check the radio's TX audio source setting first on every new radio.
- Open: the FT-891 transmitted with its VOX OFF, so something else (likely the Digirig PTT line) keyed it. Checked 2026-11-27: it is NOT in TX while the app is idle; it keys only when audio is sent.
- TX-2a (streaming encoder) and TX-2b (live PTT voice) WORK: Sal's voice decoded by FreeDV via QMX → FT-891.
- Open (2026-11-27): releasing PTT clips the tail on the receive side, and the EOO callsign doesn't arrive over the air (it does in loopback and file playback). Likely one root cause (EOO not detected → receiver drops buffered speech). Next: FreeDV Record diagnostic, then fix the end-of-over (flush mic + converter, .dataPlayedBack, longer tail).

## 3. Hypotheses to test (NOT proven yet)

1. The `.multiRoute` TX route still works with the QMX in **SSB** mode with Input = USB (only Digi mode was tested).
2. QMX VOX keys reliably from USB audio in SSB mode, and doesn't chop the start of the over (VOX attack) or hang too long after the EOO (VOX hang).
3. iOS system sounds (texts, keyboard clicks) could mix into the TX audio. Setup already asks users to silence the iPhone; we verify on the bench with a dummy load.
4. A Bluetooth headset mic can't be used for TX input while the output is the radio (multiRoute with a Bluetooth HFP input is untested). Start with the built-in iPhone mic.
5. CAT PTT over USB serial from iOS is probably not possible without MFi or DriverKit (iPad only). Research spike only; VOX is the plan.
6. FreeDV's RADE V1 TX path adds no extra filtering we must copy (V2 has a TX band-pass filter flag; V1 doesn't). Ask the PLT.

## 4. Proposed architecture (functions, no classes)

```
PTT down
  → stop RX engine (keep receiver state), switch session to .multiRoute on audioSessionQueue
  → check: output IS the radio (else refuse, show why)
  → reporterSetTransmitting(true)
  → TX engine: iPhone mic (48 kHz) → resample to 16 kHz → feature extractor (10 ms frames)
              → rade_tx() → 8 kHz IQ → real part × TX level → resample to 48 kHz → radio
PTT up
  → rade_tx_eoo() with our callsign bits (rade_text) → play out → short drain
    (ADDED 2026-11-27, learned in TX-0: keep sending ~0.5-1 s of silence AFTER the EOO before
     unkeying. Receivers process whole blocks; if the signal stops right at the EOO, the last
     block isn't processed and the callsign is lost. With VOX, the radio's VOX hang also covers this.)
  → reporterSetTransmitting(false)
  → switch session back to RX route, restart RX
```

- New C helper (like szc_rade_rx_stream): `szc_tx` opaque handle with `szc_tx_open`, `szc_tx_push(speech_16k) → modem_8k`, `szc_tx_end_of_over(callsign) → modem_8k`, `szc_tx_close`. Modeled on rade_tx_wav.c.
- New Swift file `LiveTx.swift`: session switch, TX engine, PTT state, timeout. Uses the same rxQueue/Mutex style as LiveRx.
- RX and TX share one `struct rade` context (rade_c is single-context: one Tx + one Rx). Our RX helper currently opens its own context, so the TX helper must share it or we must confirm two contexts are safe. Open item for the spike.
- PTTButton gets press/release gestures; enabled only when: callsign set, setup's license step done, radio connected, receive engine available.

## 5. Safety rules (non-negotiable)

1. Never send modem audio unless the output is the radio. (`.multiRoute` falls back to the speaker when no radio is attached.)
2. Never route received audio to the radio.
3. TX timeout: auto-unkey after a set time (proposal: 2 minutes, adjustable in Station > Transmit).
4. First PTT press each session shows the "Quiet the iPhone" reminder (Silent mode, Do Not Disturb, keyboard clicks off).
5. TX level starts LOW and is set on a dummy load first.
6. PTT is disabled if the callsign is empty or doesn't look like a callsign.

## 6. Levels

- RADE has peaks above nominal; keep the 6 dB headroom (16384 scale) and add a TX level slider (dB) in Station > Transmit.
- QMX: no ALC. Set level so VOX keys cleanly and power on the dummy load is stable; FreeDV notes TX attenuation works on the QMX (-3 dB ≈ half power).
- FT-891 (later, via Digirig): classic guidance is ALC just barely moving. To confirm against FreeDV's own docs before writing UI text.

## 7. Step-by-step plan (each step: Sal's OK before code, one step at a time)

| Step | What | Proves | Exit test |
| --- | --- | --- | --- |
| TX-0 | `szc_rade_encode_wav`: encode a speech WAV to a RADE WAV on the iPhone (Diagnostics button) | Encoder + feature extractor build and run on iOS | Our own decoder decodes the file back to clear speech; FreeDV on the Mac decodes the file too |
| TX-1 | Play that pre-made RADE file into the QMX (SSB, Input = USB, VOX) on a dummy load | TX route + VOX in SSB + levels, with no mic yet | FT-891 + FreeDV on the Mac decode it |
| TX-2 | Live mic → RADE → radio while PTT is held; EOO with callsign on release | Real-time encoder + route switching | Bench: FreeDV hears speech and shows "W6SAL" |
| TX-3 | Reporter tx_report, TX timeout, first-PTT reminder, TX level slider, PTT enabled in the UI | Polish + safety | Reporter shows Transmitting; timeout trips |
| TX-4 | On air | The real thing | Two-way RADE contact from the iPhone |

## 8. Files likely touched

- New: Spikes/ios-build/helpers/szc_rade_tx_stream.c/.h (and szc_rade_encode_file for TX-0), LiveTx.swift.
- build-ios.sh: make sure the LPCNet/FARGAN feature-extraction sources from Opus are in libopus.a/librade.a (check what rade_tx_wav.c links).
- Changed: CommsCards.swift (PTTButton gestures), LiveRxView.swift (enable PTT), StationView.swift (Transmit section: TX level, timeout, PTT method), Reporter.swift (no change expected), bridging header (+ szc_rade_tx_stream.h).

## 9. Licensing check

- rade_c (incl. rade_tx_wav.c logic), Opus/LPCNet/FARGAN: BSD. OK.
- freedv-backend rade_text (EOO text): BSD. OK.
- Nothing from Lee BX4ACP's LGPL app; nothing from freedv-backend's GPL/LGPL SocketIoClient.

## 10. Questions for the FreeDV PLT (Peter / David / Mooneer)

1. Any iPhone TX dead ends from Peter's earlier attempt?
2. Is one `struct rade` with RX and TX in the same app the intended use (single context), and is it safe to switch TX/RX on the same context?
3. Recommended TX drive guidance for RADE V1 on SSB radios (ALC / power), and any V1 TX filtering we should add.
4. Confirm the EOO text format: callsign only for V1?

## 11. Open questions for Sal

1. TX timeout default: 2 minutes OK?
2. Start with the iPhone's built-in mic only (headset mics later)?
3. OK to begin with TX-0 (offline encode test in Diagnostics)?
