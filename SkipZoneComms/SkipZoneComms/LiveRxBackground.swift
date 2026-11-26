//
//  LiveRxBackground.swift
//  SkipZone Comms: keep receiving while you visit MAP, LOG or STATION (feature D4a).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Before D4a, leaving the COMMS tab stopped receive (so the old Tests tab couldn't fight
//  over the audio session). Tests now live under Station > Diagnostics, so receive can keep
//  running across tabs. Two things must keep happening while COMMS is off screen:
//   1. Safety: speech stays muted if the output turns into the radio (route can change any time).
//   2. FreeDV Reporter: the 10-second receive report while in sync.
//  A small loop started by ContentView (the app's root, so it never stops) does both.
//  Free functions + one app-wide variable. Python analogy: a module-level global plus a
//  background asyncio task that checks it 4 times a second.
//

import Foundation
import UIKit
import AVFAudio   // FIX 2026-11-25: player.volume needs this import (Xcode 27 member import visibility)

/// The running receiver, shared by every tab. nil = not receiving.
/// (Main-actor only, like the rest of the UI code.)
var activeLiveRx: LiveRx? = nil

/// When the last 10-second receive report went out.
private var lastBackgroundRxReport = Date.distantPast

/// One housekeeping pass. Runs 4 times a second whatever tab is showing.
func liveRxBackgroundTick() {
    guard let l = activeLiveRx else { return }

    // 1. Safety mute (same rule the COMMS screen uses).
    l.player.volume = speechOutputCheck().ok ? 1 : 0

    // 2. Reporter: like FreeDV, a receive report every 10 s while in sync.
    //    Moved here from LiveRxView.refresh() so it keeps going on other tabs.
    let status = readLiveStatus()
    if status.running && status.sync && Date().timeIntervalSince(lastBackgroundRxReport) >= 10 {
        reporterSendReceive(callsign: "", snr: Int(status.snrDb.rounded()))
        lastBackgroundRxReport = Date()
    }
}

/// Started once from ContentView.task; loops until the app quits.
func runLiveRxBackgroundLoop() async {
    while !Task.isCancelled {
        liveRxBackgroundTick()
        try? await Task.sleep(for: .milliseconds(250))
    }
}

/// Stops receive from anywhere (used when Diagnostics opens, since the tests need the audio session).
func stopActiveLiveRx() {
    guard let l = activeLiveRx else { return }
    stopLiveRx(l)
    activeLiveRx = nil
    UIApplication.shared.isIdleTimerDisabled = false   // allow auto-lock again
}
