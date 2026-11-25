# Phase 1 Bench Test: FreeDV (Mac + FT-891) → QMX + SkipZone Comms (iPhone)

Created 2026-11-25 by Claude for Sal Mancuso (W6SAL). Builds on Sal's "FT-891 Digital Modes Setup Guide" (FT8/JS8 settings) and the FreeDV user manual.

**Goal:** make our own clean RADE signal so we can prove SkipZone Comms decodes it, with no dependence on propagation.

```
Mac (FreeDV 2.4.1, RADEV1, Yeti mic)
  → Digirig DR-891 → FT-891 (USB, 5 W) → DUMMY LOAD
                         ~ a few feet of leakage ~
QMX (USB, same frequency, no antenna) → USB-C → iPhone (SkipZone Comms Live RX) → Bose
```

**Why SSB mode on the FT-891, not DATA mode:** your FT8 setup uses DATA mode with OTHER DISP/SHIFT = 1500 Hz, which offsets the displayed frequency. For this test both radios must show the same suppressed-carrier frequency, so we use plain USB with the rear (Digirig) audio input. FreeDV's manual also says to use normal USB/LSB, and to keep audio processing off.

---

## A. Before you start (write these down so you can put them back)

- [ ] FT-891 **11-05 SSB MIC SELECT**: current value = ______ (default MIC)
- [ ] FT-891 **16-01 HF SSB PWR**: current value = ______ (default 100)
- [ ] FreeDV Easy Setup: current Radio Device / PTT settings (you'll switch them from the QMX to the Digirig)

## B. Station setup

- [ ] **Dummy load** on the FT-891 antenna jack. No antenna on the FT-891.
- [ ] **QMX antenna disconnected** (or a short wire). It only needs to hear the dummy-load leakage; a real antenna this close may overload it.
- [ ] Digirig connected: FT-891 DATA jack ↔ Digirig ↔ Mac USB.
- [ ] QMX connected to the **iPhone** by USB-C (not the Mac).

## C. FT-891 settings (SSB voice-style, rear audio in)

| Menu / Function | Setting | Value for this test | Why |
| --- | --- | --- | --- |
| MODE button | Mode | **USB** (20 m) | FreeDV follows SSB convention |
| 11-05 | SSB MIC SELECT | **REAR** | Takes FreeDV audio from the Digirig in SSB mode |
| 11-08 | SSB PTT SELECT | DAKY (default) | Same as your data setup |
| 16-01 | HF SSB PWR | **5** | Minimum power into the dummy load |
| 05-06 | CAT RATE | 38400 (already) | Must match FreeDV |
| 05-07 | CAT TOT | 1000 msec (already) | From your guide |
| 05-08 | CAT RTS | DISABLE (already) | CAT handles PTT |
| Function-1 | VOX | DISABLE | CAT PTT only |
| Function-1 | PRC (processor) | DISABLE | FreeDV: no speech processing |
| Function-1 | NB, NCH | DISABLE | Keep the path clean |
| Function-1 | WDH | 3000 Hz | Full width |
| Function-2 | MEQ | DISABLE | No TX EQ |
| Function-2 | DNR, DNF | DISABLE | No DSP on the signal |
| Function-2 | MTR | **ALC** | Watch ALC while setting the level |

- [ ] Frequency: a clear spot in the 20 m General phone segment (14.225 to 14.350 MHz), e.g. **14.245.00 USB**. Listen first; dummy load or not, don't sit on top of a QSO.

## D. QMX settings (receiver)

- [ ] Mode **USB**, **same frequency** as the FT-891 (e.g. 14.245.00).
- [ ] AGC **On** (defaults: Threshold S 8 etc.), VOX **Off**.
- [ ] If the iPhone shows no input level: **power-cycle the QMX, then replug USB** (last night's fix).

## E. FreeDV on the Mac (transmitter)

**Easy Setup (Tools → Easy Setup):**
- [ ] Radio Device: **USB Audio Device** (the Digirig's sound card, same name as in WSJT-X).
- [ ] Decoded audio plays back through: External Headphones (or MacBook speakers).
- [ ] Transmitted audio records through: **Yeti Stereo Microphone**.
- [ ] Radio Control: **Hamlib CAT Control**
  - Rig Model: **Yaesu FT-891**
  - Serial Device: the Digirig's port. Last night's list showed **/dev/tty.usbserial-211420**; your FT8 guide lists /dev/tty.usbserial-01A999AC0. Use whichever appears now.
  - Serial Rate: **38400**
  - PTT uses: **CAT**
  - Click **Test**: the FT-891 should key briefly into the dummy load.
- [ ] Reporting: **unchecked** for this test (so the Reporter doesn't advertise a "transmitting" station that's really a dummy load).

**Tools → Options → Rig Control:**
- [ ] Check **Use USB/LSB instead of DIGU/DIGL** (keeps the FT-891 in USB, not DATA).
- [ ] If FreeDV keeps changing the radio's mode or frequency, choose **No frequency or mode changes**.
- [ ] **Seen 2026-11-25:** every **Start Modem** flipped the FT-891 from USB to DATA (D-U/D-L). In DATA mode the FT-891's OTHER SHIFT 1500 / data filters move the signal, which caused the garbled, echoey audio. Fix: **Tools → Options → Rig Control → No frequency or mode changes** (and keep "Use USB/LSB instead of DIGU/DIGL" checked). After Start Modem, glance at the FT-891: it must still say **USB**.

**Main window:**
- [ ] Mode: **RADEV1**.
- [ ] TX Attenuation: start at **-10 dB**.
- [ ] Optional: in Tools → Options, put **W6SAL** as your callsign so FreeDV sends it in the End of Over frame (future callsign-decode test for our app).

**macOS (Sound settings):**
- [ ] Input "USB Audio Device" around 10 to 20% (from your FT8 guide; only matters for FreeDV's receive side).

## F. iPhone (receiver app)

- [ ] SkipZone Comms → **Live RX** → **Choose headphones** → Bose NC 700.
- [ ] Tap **Start receiving**. Check the route line: IN QMX Transceiver, OUT Bose.
- [ ] Screen should stay awake (new keep-awake change).

## G. Run the test

1. [ ] FreeDV: **Start Modem**.
2. [ ] Press **XMIT** (or the space bar), talk into the Yeti for about 10 seconds ("W6SAL testing SkipZone Comms..."), then release.
3. [ ] FT-891 meter on **ALC**: raise TX Attenuation toward 0 dB only until ALC **just** starts to move, then back off a little. Then switch MTR to PO: about 5 W or less.
4. [ ] iPhone Live RX: watch for
   - [ ] **SYNC green** within a second or two of keying up
   - [ ] **SNR**: expect high (strong local signal)
   - [ ] **Freq offset**: within a few Hz (if it says tens of Hz, nudge the QMX tuning)
   - [ ] **Speech in the Bose**, intelligible
   - [ ] **End of Over frames** count goes up by 1 when you release XMIT
5. [ ] Optional repeatable overs: FreeDV **Start Voice Keyer** with a recorded test message.
6. [ ] Write down: SNR, offset, sync %, EOO count, how it sounded.

## H. If it doesn't sync

- [ ] Sideband: both radios on **USB** at the same dial frequency.
- [ ] Level: iPhone input level jumps up while transmitting? If it stays near the band-noise level, move the QMX closer to the dummy load or attach a short wire.
- [ ] Overload: if the input level is near 0 dBFS or audio is distorted, move the QMX farther away.
- [ ] FT-891 actually transmitting: TX indicator and PO meter show output.
- [ ] Cross-check: FreeDV on the Mac can't decode its own TX, so if needed swap roles later (QMX into the Mac FreeDV to confirm the FT-891 signal).

## I. Put things back afterward

- [ ] FT-891 **11-05 SSB MIC SELECT** back to **MIC** (or your noted value), or your hand mic won't work on SSB.
- [ ] FT-891 **16-01 HF SSB PWR** back to your noted value.
- [ ] FreeDV Easy Setup back to the QMX (if you'll use FreeDV with the QMX again).
- [ ] FreeDV Reporting back on if wanted.
- [ ] Dummy load off, antennas back on.

---

Sources: Sal's "FT-891 Digital Modes Setup Guide" (W6SAL, Feb 2026); FreeDV User Manual sections 2.5 to 2.7 (USER_MANUAL.pdf); "Getting Started – QMX | FreeDV".
