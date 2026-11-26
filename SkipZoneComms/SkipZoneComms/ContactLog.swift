//
//  ContactLog.swift
//  SkipZone Comms: contact log storage (feature D6a).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Contacts live in one JSON file in the app's Documents folder ("contact-log.json").
//  Plain Codable structs + free functions (no SwiftData, which needs classes).
//  Python analogy: a list of dicts, json.load / json.dump to a file.
//  Times are stored as absolute moments and exported in UTC (D6b).
//

import Foundation

nonisolated struct LogContact: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var callsign: String
    var timeUTC: Date                 // when the contact happened (absolute; shown Local or UTC)
    var frequencyHz: UInt64           // dial frequency
    var band: String                  // "20 m"
    var sideband: String              // "USB" / "LSB"
    var mode: String = "RADEV1"
    var snrDb: Int?                   // SNR we decoded at our station, if any
    var rstSent: String = ""
    var rstRcvd: String = ""
    var theirGrid: String = ""
    var name: String = ""
    var notes: String = ""
    var myCallsign: String
    var myGrid: String
}

// MARK: - File

func contactLogURL() -> URL {
    FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("contact-log.json")
}

/// Newest first. Empty list if there's no file yet (or it can't be read).
func loadContacts() -> [LogContact] {
    guard let data = try? Data(contentsOf: contactLogURL()) else { return [] }
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    let list = (try? decoder.decode([LogContact].self, from: data)) ?? []
    return list.sorted { $0.timeUTC > $1.timeUTC }
}

func saveContacts(_ list: [LogContact]) {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    guard let data = try? encoder.encode(list) else { return }
    try? data.write(to: contactLogURL(), options: .atomic)
}

func addContact(_ c: LogContact) {
    var list = loadContacts()
    list.append(c)
    saveContacts(list)
}

func updateContact(_ c: LogContact) {
    var list = loadContacts()
    if let i = list.firstIndex(where: { $0.id == c.id }) {
        list[i] = c
    } else {
        list.append(c)
    }
    saveContacts(list)
}

func deleteContact(id: UUID) {
    saveContacts(loadContacts().filter { $0.id != id })
}

// MARK: - Helpers

/// A new contact pre-filled from what the app knows right now (frequency, my call/grid,
/// and the decoded callsign/SNR/time when logging from the Last heard card).
func makeContactDraft(callsign: String, snrDb: Float?, time: Date?) -> LogContact {
    let d = UserDefaults.standard
    let hz = mhzTextToHz(d.string(forKey: "stationFrequencyMHz") ?? "") ?? 0
    let call = callsign.uppercased()
    return LogContact(
        callsign: call,
        timeUTC: time ?? Date(),
        frequencyHz: hz,
        band: hz > 0 ? (quickBandName(hz: hz) ?? "") : "",
        sideband: hz > 0 ? sidebandFor(hz: hz) : "",
        snrDb: snrDb.map { Int($0.rounded()) },
        theirGrid: call.isEmpty ? "" : (gridForCallsign(call) ?? ""),
        myCallsign: (d.string(forKey: "stationCallsign") ?? "").uppercased(),
        myGrid: d.string(forKey: "stationGrid") ?? ""
    )
}

/// 14_236_000 → "14.2360"
func hzToMHzText(_ hz: UInt64) -> String {
    hz == 0 ? "" : String(format: "%.4f", Double(hz) / 1_000_000)
}
