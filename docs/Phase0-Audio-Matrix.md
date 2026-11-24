# Phase 0 Audio Matrix: SkipZone Comms

As of 2026-11-15. Source: Route Probe runs 1-4 (Spikes/logs/). Shared version for Peter VK3TPM: Claude doc "SkipZone Comms: iPhone Audio Path Results".

**Bottom line:** the dual audio path works on iPhone. TX uses multiRoute (iPhone mic in, radio out). RX uses playAndRecord + A2DP (radio in, AirPods out, AirPods picked by hand). Switching takes about 0.1 to 0.25 s each way.

## Test rig
| Item | Detail |
| --- | --- |
| Phone | iPhone 16 Pro Max (iPhone17,2), iOS 27.0.1, Xcode 27.2 (wireless debugging) |
| Radio | QRP Labs QMX over USB-C: Digi mode, VOX on, Standard audio, TX level 85-90% |
| Second interface | Digirig Mobile (CM108), route tests only |
| Headphones | AirPods Pro (Bluetooth A2DP) |
| Load | Dummy load for TX; antenna on 40 m for RX |

## Matrix
| Job | Session setup | Route iOS gave | Result | Probe test |
| --- | --- | --- | --- | --- |
| TX | `.multiRoute`, preferred input built-in mic | IN iPhone mic / OUT radio | WORKS (QMX keys via VOX at 0.9 amplitude; no speaker leak; also with Digirig) | TX3 |
| RX | `.playAndRecord` + `.allowBluetoothA2DP`, preferred input radio, AirPods picked in `AVRoutePickerView` | IN QMX / OUT AirPods | WORKS (FT8 heard on 40 m; about -47 dBFS, same on both channels) | RX4 + Listen |
| TX, regular | `.playAndRecord` (default or measurement), preferred input built-in mic | IN radio / OUT radio | FAILS (preferred input ignored) | TX1, TX2 |
| RX to speaker | `.playAndRecord`, radio in, speaker override | IN iPhone mic / OUT speaker | FAILS (input flips to iPhone mic) | RX1 |
| RX to speaker, multiRoute | `.multiRoute`, radio in | IN radio / OUT radio | FAILS (speaker not offered with USB output attached) | RX2 |
| RX to AirPods, automatic | `.playAndRecord` + A2DP, no manual pick | IN QMX / OUT QMX | FAILS (radio wins until the user picks AirPods) | RX4 |
| Baseline | `.playAndRecord`, radio in | IN radio / OUT radio | As expected | RX3 |

## PTT switching (3 overs per variant, AirPods kept 6/6, QMX keyed 6/6)
| Variant | RX to TX route | TX to RX route |
| --- | --- | --- |
| PTT-A: deactivate + reactivate session | 137-191 ms (avg ~156) | 206-215 ms (avg ~210) |
| PTT-B: change category while active | 107-124 ms (avg ~118) | 220-238 ms (avg ~232) |

Route-ready times only; engine start and A2DP playback delay come on top. Choice between A and B is deferred.

## Design rules for the real app
- In-app "Choose your headphones" route picker; set `.allowBluetoothA2DP` at launch so Bluetooth devices are listed.
- Always read `currentRoute` back; `setPreferredInput` can succeed and be ignored.
- Radios show up as a wired headset (`.headsetMic` / `.headphones`), not `.usbAudio`.
- TX audio near full scale for VOX radios (QMX ignores -12 dBFS, keys at about -1 dBFS).
- Refuse to send modem audio unless the output is the radio (multiRoute falls back to the speaker with no radio).
- Never route received audio to the radio (VOX would key it).
- QMX USB receive drops to about -120 dBFS while it transmits: usable as a "radio keyed" check.

## Not yet tested
- Hand-picked AirPods surviving app relaunch and radio unplug/replug.
- Wired headphones via USB-C hub + Apple USB-C to 3.5 mm adapter (multiRoute with two USB devices).
- FT-891 + Digirig keyed by Data VOX.
- VOX attack clipping the start of a RADE over; VOX hang tail after EOO.
- RADE through QMX polar SSB on air.
