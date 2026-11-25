//
//  StationMap.swift
//  SkipZone Comms: live table of FreeDV Reporter stations (feature C3), fed by the
//  Reporter connection, plus a callsign → grid memory for offline "last known" pins.
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Event fields as read from freedv-backend FreeDVReporter.cpp handlers (BSD):
//    new_connection  {sid, callsign, grid_square, version, rx_only, connect_time, last_update}
//    remove_connection {sid, ...}
//    freq_change     {sid, callsign, grid_square, freq, last_update}
//    tx_report       {sid, callsign, grid_square, mode, transmitting, last_tx, last_update}
//    rx_report       {sid (the receiver), receiver_callsign, receiver_grid_square, callsign, snr, mode}
//    message_update  {sid, message, last_update}
//    bulk_update     [[eventName, data], ...]  (replay of everything when we connect)
//  Structs and free functions only. Python analogy: a dict of dataclasses keyed by session id.
//

import Foundation
import Synchronization

nonisolated struct ReporterStation: Sendable, Identifiable {
    var id: String                 // server session id ("sid")
    var callsign = ""
    var grid = ""
    var version = ""
    var rxOnly = false
    var freqHz: UInt64 = 0
    var mode = ""
    var transmitting = false
    var lastTx = ""
    var message = ""
    var heardCallsign = ""         // last station this one reported hearing
    var heardSnr: Int? = nil
}

nonisolated let reporterStations = Mutex<[String: ReporterStation]>([:])

nonisolated func readReporterStations() -> [ReporterStation] {
    reporterStations.withLock { Array($0.values) }
}

nonisolated func clearReporterStations() {
    reporterStations.withLock { $0.removeAll() }
}

/// Parse one Socket.IO event body ("[name, data]") and update the table.
nonisolated func applyReporterEventJSON(_ body: Substring) {
    guard let data = body.data(using: .utf8),
          let array = try? JSONSerialization.jsonObject(with: data) as? [Any],
          let name = array.first as? String else { return }
    let payload = array.count > 1 ? array[1] : nil
    if name == "bulk_update", let items = payload as? [Any] {
        for item in items {
            if let pair = item as? [Any], let n = pair.first as? String,
               let d = pair.count > 1 ? pair[1] as? [String: Any] : nil {
                applyReporterEvent(name: n, data: d)
            }
        }
    } else if let d = payload as? [String: Any] {
        applyReporterEvent(name: name, data: d)
    }
}

nonisolated func applyReporterEvent(name: String, data: [String: Any]) {
    guard let sid = data["sid"] as? String else { return }
    let callsign = data["callsign"] as? String
    let grid = data["grid_square"] as? String

    if name == "remove_connection" {
        reporterStations.withLock { _ = $0.removeValue(forKey: sid) }
        return
    }

    reporterStations.withLock { table in
        var s = table[sid] ?? ReporterStation(id: sid)
        switch name {
        case "new_connection":
            if let c = callsign { s.callsign = c }
            if let g = grid { s.grid = g }
            if let v = data["version"] as? String { s.version = v }
            if let r = data["rx_only"] as? Bool { s.rxOnly = r }
        case "freq_change":
            if let c = callsign, !c.isEmpty { s.callsign = c }
            if let g = grid, !g.isEmpty { s.grid = g }
            if let f = data["freq"] as? NSNumber { s.freqHz = f.uint64Value }
        case "tx_report":
            if let c = callsign, !c.isEmpty { s.callsign = c }
            if let g = grid, !g.isEmpty { s.grid = g }
            if let m = data["mode"] as? String { s.mode = m }
            if let t = data["transmitting"] as? Bool { s.transmitting = t }
            if let lt = data["last_tx"] as? String { s.lastTx = lt }
        case "rx_report":
            // sid is the RECEIVER; "callsign" is who they heard.
            if let rc = data["receiver_callsign"] as? String, !rc.isEmpty { s.callsign = rc }
            if let rg = data["receiver_grid_square"] as? String, !rg.isEmpty { s.grid = rg }
            if let heard = data["callsign"] as? String, !heard.isEmpty { s.heardCallsign = heard }
            if let snr = data["snr"] as? NSNumber { s.heardSnr = snr.intValue }
            if let m = data["mode"] as? String { s.mode = m }
        case "message_update":
            if let m = data["message"] as? String { s.message = m }
        default:
            return
        }
        table[sid] = s
    }

    if let c = callsign, let g = grid, !c.isEmpty, !g.isEmpty {
        rememberGrid(callsign: c, grid: g)
    }

    // ADDED 2026-11-25 (game mode): a named receive report = a shot from sender to receiver.
    if name == "rx_report", let heard = data["callsign"] as? String, !heard.isEmpty {
        let receiver = (data["receiver_callsign"] as? String) ?? ""
        if heard.uppercased() != receiver.uppercased() {
            queueMapShot(from: heard, toSid: sid, toCallsign: receiver,
                         snr: (data["snr"] as? NSNumber)?.intValue)
        }
    }
}

// MARK: - Shots for the map "game mode" (ADDED 2026-11-25)

/// "fromCallsign was heard by toSid (nil = by me) at snr dB", animated as a shot on the map.
nonisolated struct MapShot: Sendable, Identifiable {
    let id: UUID
    let fromCallsign: String
    let toSid: String?
    let toCallsign: String     // receiver's callsign (used to spot duplicates and "me")
    let snr: Int?
    let start: Date
}

nonisolated let mapShots = Mutex<[MapShot]>([])
nonisolated let mapShotLifetime: TimeInterval = 3.0

nonisolated func queueMapShot(from callsign: String, toSid: String?, toCallsign: String, snr: Int?) {
    let now = Date()
    let from = callsign.uppercased()
    let to = toCallsign.uppercased()
    mapShots.withLock { shots in
        shots.removeAll { now.timeIntervalSince($0.start) > mapShotLifetime }
        // Skip duplicates (e.g. our own decode plus the server's echo of our report).
        if shots.contains(where: { $0.fromCallsign == from && $0.toCallsign == to
                                   && now.timeIntervalSince($0.start) < 2 }) {
            return
        }
        shots.append(MapShot(id: UUID(), fromCallsign: from, toSid: toSid, toCallsign: to,
                             snr: snr, start: now))
        if shots.count > 20 { shots.removeFirst(shots.count - 20) }
    }
}

nonisolated func readMapShots() -> [MapShot] {
    let now = Date()
    return mapShots.withLock { shots in
        shots.filter { now.timeIntervalSince($0.start) <= mapShotLifetime }
    }
}

// MARK: - Callsign → grid memory (offline "last known" pins)

nonisolated let callsignGridCacheKey = "callsignGridCache"

nonisolated func rememberGrid(callsign: String, grid: String) {
    let d = UserDefaults.standard
    var cache = d.dictionary(forKey: callsignGridCacheKey) as? [String: String] ?? [:]
    let key = callsign.uppercased()
    guard cache[key] != grid else { return }
    cache[key] = grid
    if cache.count > 5000 { cache.removeAll() }      // simple cap; it refills while online
    d.set(cache, forKey: callsignGridCacheKey)
}

nonisolated func rememberedGrid(callsign: String) -> String? {
    let cache = UserDefaults.standard.dictionary(forKey: callsignGridCacheKey) as? [String: String]
    return cache?[callsign.uppercased()]
}

// MARK: - Bands (for the map filter)

nonisolated struct HamBand: Sendable {
    let name: String
    let lowHz: UInt64
    let highHz: UInt64
}

nonisolated let hamBands: [HamBand] = [
    HamBand(name: "160 m", lowHz: 1_800_000, highHz: 2_000_000),
    HamBand(name: "80 m", lowHz: 3_500_000, highHz: 4_000_000),
    HamBand(name: "60 m", lowHz: 5_330_000, highHz: 5_410_000),
    HamBand(name: "40 m", lowHz: 7_000_000, highHz: 7_300_000),
    HamBand(name: "30 m", lowHz: 10_100_000, highHz: 10_150_000),
    HamBand(name: "20 m", lowHz: 14_000_000, highHz: 14_350_000),
    HamBand(name: "17 m", lowHz: 18_068_000, highHz: 18_168_000),
    HamBand(name: "15 m", lowHz: 21_000_000, highHz: 21_450_000),
    HamBand(name: "12 m", lowHz: 24_890_000, highHz: 24_990_000),
    HamBand(name: "10 m", lowHz: 28_000_000, highHz: 29_700_000),
]

nonisolated func bandName(for hz: UInt64) -> String? {
    hamBands.first { hz >= $0.lowHz && hz <= $0.highHz }?.name
}
