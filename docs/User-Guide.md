# SkipZone Comms User Guide

FreeDV RADE digital voice for iPhone and iPad.
*Talk through the skip zone.*

---

> **Source text for the in-app User guide** (Settings > User guide, UserGuideView.swift, added 2026-12-03). If you change one, change the other.
>
> Decisions (Sal, 2026-12-03):
> 1. **TX audio level: defaults to +5 dB** (changed 2026-12-07 after iPad testing; was 0 dB). Each operator adjusts from there.
> 2. **Wired headphones stay "Muted".** The safety rule stays; this guide tells people to use Bluetooth headphones or the iPhone speaker.
> 3. **Tap-mode wording will follow the mode** (Session 6 text fix).

---

## 1. What SkipZone Comms does

SkipZone Comms turns your iPhone or iPad into a FreeDV RADE digital voice station. Plug an HF radio into the iPhone's USB-C port, and the app:

- **Receives** RADE: decodes digital voice from stations around the world and plays it in your headphones, with a waterfall, signal-to-noise ratio (SNR) and the callsign of the station you just heard.
- **Transmits** RADE: your voice goes in the iPhone's microphone, gets encoded, and goes out through your radio. Your callsign is sent automatically at the end of every over.
- **Shows the map**: FreeDV Reporter (qso.freedv.org) stations worldwide, who is transmitting now, and who is hearing whom.
- **Logs contacts**: one tap from the station you just heard, with ADIF and CSV export for your logging program.

It is free, with no ads and no subscription.

**SkipZone Comms is an independent app, compatible with FreeDV RADE. It is not the official FreeDV app.** For that, visit freedv.org. See Settings > More > Acknowledgements for the team that made RADE possible.

---

## 2. Before you start

### What you need
- An iPhone or iPad with USB-C, running iOS/iPadOS 18 or later.
- An SSB radio with a USB sound card, connected to the iPhone's USB-C port. Either the radio has USB audio built in (like the QRP Labs QMX), or it uses an interface (like a Digirig).
- **Bluetooth headphones** (or the iPhone's speaker) to hear decoded voice. See "Why does it say Muted?" below.
- **Headphones are for listening only.** When you transmit, you talk into the iPhone's own microphone (at the bottom edge); the headphone mic isn't used.
- For transmitting: an amateur radio license, or a licensed control operator right there with you. Anyone can listen.

### How the app keys your radio: VOX
**SkipZone Comms is built to key your radio with VOX.** The app sends audio to the radio, and the radio's VOX (or its automatic keying on incoming audio) switches it to transmit. The iPhone does not send CAT or PTT commands to the radio.

That keeps things simple and works with a single USB cable. It also means:
- Your radio must have VOX, or an interface that keys on audio.
- Anything the iPhone plays can key the radio. Quiet the iPhone before every session (Section 6).

### Radios tested so far
**This app has only been tested on two radios:**
- **QRP Labs QMX mini** (USB-C straight to the iPhone)
- **Yaesu FT-891** with a **Digirig DR-891** interface

Other SSB radios with a USB sound card and VOX should work, but they have not been tried yet. On any new radio, check the transmit audio source setting first; it is the most common reason a radio won't transmit. If you get another radio working, the details would make a great addition to Radio setup tips.

---

## 3. Why RADE gets through when SSB doesn't

Here is the short version: **5 W of RADE can do roughly what 100 W of SSB does.** Here is where that comes from.

### A 30-second decibel primer
Radio people measure power ratios in decibels (dB):
- **3 dB** = 2 times the power
- **10 dB** = 10 times the power
- **13 dB** = 20 times the power (100 W is 20 times 5 W)

So the question is whether RADE gives you about 13 dB over SSB. Two separate effects add up.

### Effect 1: the receiver hears deeper into the noise (about 9 dB)
RADE uses a neural network (a "radio autoencoder") on both ends. The receiver is trained to rebuild speech from a signal that is badly buried in noise.

In David Rowe's tests, speech recognition software scored how much of the speech came through. RADE reached a 10% word error rate at **3 dB SNR**. SSB needed **12 dB SNR** for the same result. That is about **9 dB** in RADE's favor.

### Effect 2: more average power for the same peak (about 5 dB)
Your amplifier is limited by **peak** power. SSB voice is spiky: short loud peaks with a much lower average. RADE sends a steady signal, so for the same peak power it puts more **average** power on the air. David Rowe estimates this is worth roughly another **5 dB**.

### Adding it up
9 dB + 5 dB = about **14 dB**, which is about 25 times the power. Going from 5 W to 100 W is 20 times, or 13 dB. So in these tests, **5 W of RADE is roughly on par with 100 W of SSB.** In an over-the-air test on a 2,000 km path, RADE delivered about 5 dB more power to the receiver than SSB from the same amplifier.

### Keep me honest
- These numbers come from lab simulations on modeled radio paths, scored by speech recognition software. They are not a promise for every contact.
- Digital voice has a cliff. SSB fades out gradually as conditions get worse; RADE stays clear and then stops, at around -2 dB SNR for RADE V1.
- Propagation, noise at the other station, and antennas still matter more than anything.

Sources: [Testing RADE with Automatic Speech Recognition (David Rowe, Dec 2024)](https://freedv.org/david-dec-2024-testing-rade-with-automatic-speech-recognition/) · [David's FreeDV Update, June 2024](https://freedv.org/davids-freedv-update-june-2024/) · [RADE: Radio Autoencoder](https://freedv.org/radio-autoencoder/)

---

## 4. Quick start: from install to your first decode

1. **Run setup** (about 3 minutes). It opens the first time you launch the app. You'll pick who's operating, enter your callsign and grid square, connect the radio and headphones, quiet the iPhone, confirm how you talk on the air (into the iPhone, not your headphones), and choose whether to show up on the map.
2. **Plug in the radio.** Radio (or interface) into the iPhone's USB-C port.
3. **Set the radio to SSB.** USB or LSB, never a Digi or Data mode. **LSB below 10 MHz, USB above 10 MHz.** The channels near 5.3 MHz use USB.
4. **Tune to a calling frequency.** 14.236 MHz USB during the day, or 7.177 MHz LSB in the evening.
5. **Pick your headphones.** On COMMS, tap the **LISTENING ON** tile and choose your Bluetooth headphones.
6. **Tap "Start receiving".** RADE sounds like a soft hiss on a normal SSB radio, and on the waterfall it looks like a wide block centered near 1.5 kHz. When the app locks on, the status strip shows **SYNC** and an SNR.

No signal yet? That's normal; RADE activity comes and goes. Check the MAP tab for stations transmitting now, and set your frequency to match.

---

## 5. The COMMS tab

COMMS is where you listen and talk. From top to bottom:

### FREQUENCY tile
- Shows the frequency you told the app (default 14.236), with sideband and band (for example "MHz · USB · 20 m").
- **The app does not tune your radio.** The iPhone can't read the radio's dial, so this is the number you type to match the radio. It's used for the log, FreeDV Reporter, and the MAP's "Same freq as me" filter.
- Tap it to open **Frequencies**:
  - **Type any frequency** at the top, then tap the blue **"Use 14.236 MHz"** button (it shows whatever you typed). The keyboard bar has a **Use** button too. Band and sideband appear as you type; an orange note warns you if the number isn't in a ham band the app knows.
  - **FreeDV calling frequencies (HF)**, low to high. **14.236 is highlighted as "Most used."** The one you're on has a checkmark. These are common meeting spots, not rules; use any frequency your license allows.
  - **VHF / UHF calling (US band plan).** FM calling channels are greyed out for reference only, because RADE needs SSB.

### LISTENING ON tile
- Shows where decoded voice plays (for example "AirPods Pro") and either **Connected** (green) or **Muted** (orange).
- **Tap anywhere on the tile** to open Apple's audio picker and choose headphones. You can also do this in Settings > Headphones.

**Why does it say Muted?** For safety, the app never plays decoded speech into anything that could be the radio. To the iPhone, a radio looks like a wired headset, so the app mutes speech whenever the output is wired, USB or line-out. **Wired headphones, including USB-C ones, will show Muted.** Use Bluetooth headphones or the iPhone's speaker. Bluetooth headphones must be paired in the iPhone's Settings app first.

**Headphones are for listening only.** When you transmit, talk into the iPhone's own microphone (at the bottom edge), not your headphones.

### Start receiving / Stop
- Blue **Start receiving** turns red **Stop** once it's running.
- **Receive keeps running on every tab.** Switching to MAP or LOG doesn't stop it.
- The app keeps the screen awake while receiving, because a locked iPhone suspends the app.

### Waterfall
- Shows audio from 0 to 3 kHz scrolling down, with a red line at 1.5 kHz where a RADE signal is centered.
- A RADE signal is a wide, even block of color around that line.

### PTT button
- **HOLD TO TALK** (default): press and hold to transmit, release to send your callsign and go back to receive.
- **TAP TO TALK** (Settings > Transmit > Tap to talk): tap once to transmit, tap again to stop. Good for long overs.
- See Section 6 for the full transmit walkthrough.

### LAST HEARD card
- Shows the last callsign decoded, in orange, with a country flag, name and city (if found online), grid, SNR, time and distance.
- **Callsigns appear when an over ends.** RADE sends the callsign in an "end of over" frame, so you'll hear the voice first and see the callsign a moment after the station stops talking.
- Tap the callsign for details (Section 11). Tap **LOG** to open a contact already filled in.
- Grid and distance only show if that station is on FreeDV Reporter (or was seen there before).

### Status strip
- **SYNC** (green dot) and **SNR** when locked on a RADE signal; **Searching...** while listening without a lock; **Idle** when stopped.
- **Input level** in dBFS: red "(too hot)" above -6 dBFS, orange "(very quiet)" below -70 dBFS. About -47 dBFS is typical band noise.
- **"Tuning looks off"** appears if you stay in sync with a large frequency offset. Good SNR with robotic, garbled speech usually means the two stations aren't on exactly the same frequency and sideband.

### Details (tap to open)
Frequency offset, sync percentage, end of over frames received, seconds of speech decoded, and dropped samples (only shown if there are any). Handy when something sounds wrong.

### Audio (tap to open)
- **Preset**: Flat (default), Voice Booster, Clarity, Warm, Easy Listening, Loud & Clear. Each one sets bass, mid, treble and volume.
- **Radio input** (-12 to +24 dB): fixes a radio that is too quiet or too hot. It does not improve weak-signal copy.
- **Speech volume** (0 to +18 dB): boost only.
- **Bass / Mid / Treble** (-12 to +12 dB each). Moving any slider changes the preset to "Custom."
- **Reset audio to flat** sets everything back to 0.

These only change what you hear. They never change what you transmit.

---

## 6. Transmitting

### Before every session: quiet the iPhone
When you transmit, the iPhone's sound goes to the radio. A text alert, keyboard click or lock sound could go out over the air.
- **Silent mode on** (SkipZone Comms still plays in Silent mode)
- **Do Not Disturb or a Focus on**
- **Keyboard clicks and Lock Sound off** (Settings > Sounds & Haptics)

The first time you press PTT after opening the app, a **"Quiet the iPhone first"** reminder appears; it also reminds you to hold the iPhone close to your mouth. Tap **Done, let me transmit**, then press PTT again.

### Step by step
1. **Check the frequency first.** Make sure it's clear before you call.
2. **Check the radio.** SSB (not Data), correct sideband, VOX ready, sensible power. Use a dummy load for your first test.
3. **Press and hold HOLD TO TALK** (or tap TAP TO TALK). The button shows **KEYING...**, then turns red: **TRANSMITTING**.
4. **Talk normally** into the iPhone's own microphone (bottom edge), not your headphones. A **Mic** readout appears under the button: aim for the green band, and avoid red (peaks too hot).
5. **Release** (or tap again). The button shows **SENDING ID...** while the app sends your callsign and a short tail, then goes back to receive.

### Things that happen automatically
- **Your callsign is sent at the end of every over.** You don't need to do anything.
- **2-minute limit.** Transmit stops after 2 minutes, in both hold and tap modes, and still sends your callsign.
- **Leaving COMMS stops transmitting** and sends your callsign.
- **Receive pauses during your over** and comes back on afterward (if it was on).
- **The app refuses to transmit** if the output isn't the radio: "Not transmitting: the output is ..., not the radio."

### Why the PTT button might be greyed out
- "Set your callsign in Settings to transmit"
- "Finish setup (Settings > Run setup again) to transmit"
- "Starting receive..." (wait a moment)

### Getting the level right
- **TX audio level starts at +5 dB** (Settings > Transmit). Test on a dummy load: dial it back if the ALC is pegged, nudge it up if the radio won't key.
- Watch the radio's ALC meter: barely moving is right. If ALC is pegged, lower the TX level.
- Leave **Mic AGC + limiter** on. It keeps your voice steady and stops clipping before it's encoded.
- Leave **Voice presence EQ** off. RADE's voice model rebuilds your speech, and EQ can change who you sound like. (We tried it. It did not sound like Sal.)

---

## 7. The MAP tab

The map shows FreeDV Reporter stations. **It's empty unless FreeDV Reporter is on** (Settings > FreeDV Reporter).

- **Band picker**: All bands, or one HF band from 160 m to 10 m. VHF/UHF stations only show under All bands.
- **Same freq as me**: only stations within 3 kHz of your frequency on the FREQUENCY tile.
- **Pins:**
  - Blue person: you (needs your grid square)
  - Orange antenna: other stations
  - Red, wobbling and rippling: transmitting right now
  - Grey "?": the station you last heard, at its last known location
- **Signal paths:** when any station reports hearing another, a cyan line draws along the great-circle path, the receiving station's pin pops, and the SNR flashes. It's a live picture of who is hearing whom.
- **Tap a pin** for the station card: callsign, grid, frequency, status (Transmitting now, Listening, Receive only, or last TX time), who they heard, their message, the software they use, and distance.

---

## 8. The LOG tab

### Adding contacts
- **From COMMS:** tap **LOG** on the LAST HEARD card. Callsign, time, SNR, frequency, band, sideband, their grid (if known) and your station are filled in.
- **By hand:** tap **+** on the LOG tab.
- **Save** stays grey until there's a callsign. Name, grid, signal reports and notes are optional.

### Managing the log
- Contacts are grouped by day. Tap one to edit it.
- **Swipe left to delete. There's no undo**, so export now and then.
- Times are saved in UTC and shown in local time (or UTC; see Settings > Display).

### Exporting
Tap **Export**, then choose:
- **Format:** **ADIF** (for logging programs, LoTW and QRZ) or **CSV** (for Numbers, Excel or Google Sheets).
- **Range:** Last day, Last week, Last month, Last year or All time. These are rolling windows: "Last week" means the last 7 days.
- Tap **Share** to send it to Mail, Files, AirDrop or Messages.

ADIF files use mode **DIGITALVOICE**, submode **FREEDV**, with "RADE V1" and the SNR in the comment. Times in exported files are always UTC.

---

## 9. The SETTINGS tab

From top to bottom:

- **Radio setup tips** (orange card): exact settings for the QMX and FT-891, TX level advice, and bench testing tips. Start here with a new radio.
- **Station:** your callsign and grid square. **Use GPS for my grid** fills in the grid from your location, at 4 or 6 characters. Your location is only used to work out your grid.
- **Radio frequency (dial, MHz):** the same number as the FREQUENCY tile on COMMS. Type what your radio shows.
- **Headphones:** where decoded voice plays right now, and a **Choose headphones** button.
- **Transmit:**
  - **PTT method:** Radio VOX
  - **Tap to talk:** off = press and hold; on = tap to start, tap to stop
  - **TX audio level:** -12 to +10 dB, starts at +5 dB; test on a dummy load
  - **Mic AGC + limiter:** on (recommended)
  - **Voice presence EQ:** off (recommended)
- **Display:** time as Local or UTC; distances in miles or kilometers. Log exports always use UTC.
- **FreeDV Reporter:**
  - **Message:** shows in the Message column on qso.freedv.org, for example your name and town. Edits go live as you type.
  - **Report to qso.freedv.org:** needs a callsign and a valid grid square.
  - **Status:** Off, Connecting..., Connected or Error.
- **Callsign lookup:** **Look up names online** (on by default), plus an optional HamQTH login for callsigns outside the US (see Section 11).
- **More:**
  - **Diagnostics (decode tests):** test tools (Section 12). Opening it stops receive on COMMS.
  - **Acknowledgements:** the FreeDV team and open-source licenses.
  - **Run setup again:** walks through setup from the start.

---

## 10. FreeDV Reporter and your privacy

FreeDV Reporter is optional and off until you turn it on. **When it's on, this is shared publicly on qso.freedv.org:**
- your callsign and grid square (a 6-character grid narrows your location to a few kilometers)
- the frequency you set in the app, and your message
- when you're transmitting
- the stations you hear, with SNR

Good to know:
- While you're receiving a RADE signal, the app sends a report every 10 seconds. Until a callsign is decoded, the site shows "--" for RX Callsign; that's normal.
- **The site shows one row per callsign.** Don't report from the FreeDV desktop app and SkipZone Comms with the same callsign at the same time.
- Turning Reporter off also clears the MAP.
- If Reporter was on when you closed the app, it turns back on at the next launch.

---

## 11. Callsign details and lookup

Tap a callsign on the LAST HEARD card to see:
- name, city and country (with flag)
- grid, distance and bearing
- signal (SNR) and when you last heard them
- an **Open on QRZ.com** link

Where the details come from:
- **Country and flag:** cty.dat, built into the app, so it always works, even offline.
- **US callsigns:** callook.info (FCC license data). No account needed.
- **Everyone else:** HamQTH.com. Make a free account at hamqth.com, then enter it in Settings > Callsign lookup and tap **Save and test HamQTH login**. Your password is stored in the iPhone Keychain.
- Only names and city/state are shown, never street addresses.
- Results are remembered for 30 days. A "not found" is remembered for 1 day, so if you add a HamQTH login later, older callsigns may take up to a day to fill in.

---

## 12. Diagnostics

Settings > More > Diagnostics holds the test tools used to build the app. Opening it stops receive on COMMS.

- **Decode test recording:** decodes a built-in 60-second RADE recording. If it syncs and plays speech, the decoder works on your device.
- **Stream test:** the same recording, decoded the way live audio is (20 ms at a time).
- **TX encoder tests:** encodes speech with your callsign and decodes it back on the iPhone, so you can check the transmit side without a radio.
- **Play a RADE file to the radio (TX-1):** sends a test tone or a RADE file to the radio. **Dummy load only.** It asks you to confirm first and stops if you leave the screen.

For safety, test playback never goes to the radio. Unplug the radio before you tap Play.

---

## 13. Troubleshooting

| What you see | Try this |
|---|---|
| "No radio found" | Plug the radio (or interface) into USB-C. Unplug and replug if it was already in. |
| The Listening On tile says **Muted** | The output is wired or the radio. Tap the tile and choose Bluetooth headphones or the iPhone speaker. |
| No audio at all, waterfall dark | Check the radio's volume and USB audio settings. Input level below -80 dBFS means little or no audio is arriving. |
| Input level "(too hot)" | Lower the radio's output or the Audio > Radio input slider. On a bench with two radios close together, turn on the receiver's attenuator. |
| Waterfall shows the signal but no SYNC | Check the sideband: LSB below 10 MHz, USB above. Make sure the radio isn't in a Data or Digi mode. |
| SYNC with good SNR, but robotic, garbled speech | The frequencies don't quite match. Both stations must be on the same dial frequency and sideband. |
| "The audio route changed and the engine stopped" | Tap Stop, then Start receiving. |
| PTT is greyed out | Read the line under the button: set your callsign, or finish setup. |
| Transmitting, but the radio doesn't key | Check the radio's transmit audio source (QMX: Menu > SSB > Input = USB, not Auto; FT-891: 11-05 SSB MIC SELECT = REAR) and that VOX is set up. |
| Radio keys, but nobody decodes you | Lower TX audio level if ALC is pegged. Ask a station to check your frequency and sideband. |
| Callsign missing at the end of an over | The end-of-over frame was lost. Weak signals or receiver overload can do it. On a bench, use the attenuator. |
| Bluetooth headphones gone after transmitting | Tap the Listening On tile and pick them again. |
| The radio took over after turning it off and on | iOS sends audio to a newly connected USB device. Tap the orange banner on COMMS (or the Listening On tile) and pick your headphones again. Speech stays muted until you do. |
| MAP is empty | Turn on FreeDV Reporter in Settings, with a callsign and valid grid. |
| App stopped when the screen locked | iOS suspends apps on lock. The app keeps the screen awake while it's running; don't lock it manually during a session. |

---

## 14. Glossary

- **RADE:** Radio Autoencoder, the FreeDV digital voice mode this app uses (RADE V1). A neural network encodes and decodes speech.
- **FreeDV:** the open-source HF digital voice project behind RADE (freedv.org).
- **SNR:** signal-to-noise ratio, in dB. Higher is better.
- **SYNC:** the receiver has locked on to a RADE signal.
- **Over:** one transmission, from keying up to letting go.
- **End of over (EOO):** a short frame at the end of every over that carries the callsign.
- **VOX:** voice-operated transmit. The radio transmits when it hears audio.
- **ALC:** automatic level control, the radio's meter for "too much audio in."
- **dBFS:** decibels relative to full scale (digital audio level; 0 is the maximum).
- **Grid square:** a Maidenhead locator, like CM97 or CM97bg.
- **ADIF:** the standard file format for ham radio logs.
- **Dummy load:** a resistor that takes your transmitter's power without radiating it. Use one for every first test.

---

## 15. Thank you

RADE is the work of David Rowe VK5DGR and the FreeDV team: Peter Marks VK3TPM, Mooneer Salem K6AQ, Walter Holmes K5WH, and the rest of the FreeDV Project Leadership Team. Country data is from cty.dat by Jim Reisert AD1C. Full credits and licenses are in Settings > More > Acknowledgements.

---

## A note from Sal, W6SAL

I built SkipZone Comms because I wanted every ham to be able to hear what RADE can do, with gear that's already in their pocket. It's been tested on exactly two radios on my bench, so if something doesn't work with yours, I want to hear about it. Keep me honest, and I'll keep making it better.

73,
Sal W6SAL
