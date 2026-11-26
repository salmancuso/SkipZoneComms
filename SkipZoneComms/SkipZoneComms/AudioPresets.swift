//
//  AudioPresets.swift
//  SkipZone Comms: one-tap speech EQ presets for the Live RX "Audio" card.
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  A preset sets Bass / Mid / Treble / Speech volume (dB). It never touches
//  Radio input, because that depends on the radio, not on taste.
//  Values are starting guesses; tune them by ear on the bench.
//
//  Python analogy: AudioPreset is a small frozen dataclass; audioPresets is a list of them.
//

import Foundation

struct AudioPreset: Identifiable {
    let id: String
    let name: String
    let bassDb: Double
    let midDb: Double
    let trebleDb: Double
    let volumeDb: Double
    let useFor: String
}

let audioPresets: [AudioPreset] = [
    AudioPreset(id: "flat", name: "Flat",
                bassDb: 0, midDb: 0, trebleDb: 0, volumeDb: 0,
                useFor: "Straight from the decoder"),
    AudioPreset(id: "voiceBooster", name: "Voice Booster",
                bassDb: -3, midDb: 4, trebleDb: 3, volumeDb: 6,
                useFor: "Everyday listening, more presence"),
    AudioPreset(id: "clarity", name: "Clarity",
                bassDb: -6, midDb: 3, trebleDb: 6, volumeDb: 6,
                useFor: "Weak signals: cut the mud, sharpen consonants"),
    AudioPreset(id: "warm", name: "Warm",
                bassDb: 4, midDb: 0, trebleDb: -2, volumeDb: 3,
                useFor: "Softens the robotic edge"),
    AudioPreset(id: "easyListening", name: "Easy Listening",
                bassDb: 2, midDb: -2, trebleDb: -4, volumeDb: 0,
                useFor: "Long sessions, less ear fatigue"),
    AudioPreset(id: "loudClear", name: "Loud & Clear",
                bassDb: -4, midDb: 6, trebleDb: 4, volumeDb: 12,
                useFor: "Noisy rooms and field days"),   // CHANGED 2026-11-25: inclusive wording (was "(JOTA)")
]

/// The preset whose values match the sliders exactly, or nil ("Custom").
func matchingPreset(bassDb: Double, midDb: Double, trebleDb: Double, volumeDb: Double) -> AudioPreset? {
    audioPresets.first {
        $0.bassDb == bassDb && $0.midDb == midDb && $0.trebleDb == trebleDb && $0.volumeDb == volumeDb
    }
}
