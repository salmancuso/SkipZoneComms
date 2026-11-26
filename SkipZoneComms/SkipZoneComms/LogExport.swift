//
//  LogExport.swift
//  SkipZone Comms: export the contact log as ADIF or CSV (feature D6b).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  ADIF (.adi): MODE DIGITALVOICE + SUBMODE FREEDV (official submode since ADIF 3.1.6;
//  there is no RADE-specific submode yet, so "RADE V1" goes in COMMENT).
//  Sources: https://www.adif.org/317/ADIF_317.htm , https://adif.org.uk/316/ADIF_316.htm
//  All dates/times are UTC, whatever the display setting.
//  Free functions + small enums/structs. Python analogy: a module of "to_adif()/to_csv()" helpers.
//

import SwiftUI
import Foundation

// MARK: - Choices

enum ExportFormat: String, CaseIterable, Identifiable {
    case adif = "ADIF"
    case csv = "CSV"
    var id: String { rawValue }
    var fileExtension: String { self == .adif ? "adi" : "csv" }
    var blurb: String {
        self == .adif ? "For logging programs, LoTW and QRZ" : "For Numbers, Excel or Google Sheets"
    }
}

enum ExportRange: String, CaseIterable, Identifiable {
    case day = "Last day"
    case week = "Last week"
    case month = "Last month"
    case year = "Last year"
    case all = "All time"
    var id: String { rawValue }
    var fileTag: String {
        switch self {
        case .day: return "day"
        case .week: return "week"
        case .month: return "month"
        case .year: return "year"
        case .all: return "all"
        }
    }
}

/// Contacts inside the range, oldest first (the usual order in a log file).
func contactsIn(_ range: ExportRange, from all: [LogContact], now: Date = Date()) -> [LogContact] {
    let cal = Calendar(identifier: .gregorian)
    let start: Date?
    switch range {
    case .day: start = cal.date(byAdding: .day, value: -1, to: now)
    case .week: start = cal.date(byAdding: .day, value: -7, to: now)
    case .month: start = cal.date(byAdding: .month, value: -1, to: now)
    case .year: start = cal.date(byAdding: .year, value: -1, to: now)
    case .all: start = nil
    }
    let picked = start.map { s in all.filter { $0.timeUTC >= s } } ?? all
    return picked.sorted { $0.timeUTC < $1.timeUTC }
}

// MARK: - UTC formatting

private func utcString(_ date: Date, _ format: String) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = TimeZone(identifier: "UTC")
    f.dateFormat = format
    return f.string(from: date)
}

private func snrText(_ s: Int?) -> String {
    guard let s else { return "" }
    return "\(s >= 0 ? "+" : "")\(s)"
}

// MARK: - ADIF

/// One ADIF field: <NAME:length>value  (skipped when empty).
private func adifField(_ name: String, _ value: String) -> String {
    let v = value.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !v.isEmpty else { return "" }
    return "<\(name):\(v.utf8.count)>\(v) "
}

func makeADIF(_ list: [LogContact]) -> String {
    var out = "SkipZone Comms ADIF export\n"
    out += adifField("ADIF_VER", "3.1.6")
    out += adifField("PROGRAMID", "SkipZone Comms")
    out += adifField("PROGRAMVERSION", "0.1")
    out += adifField("CREATED_TIMESTAMP", utcString(Date(), "yyyyMMdd HHmmss"))
    out += "<EOH>\n\n"

    for c in list {
        var comment = "RADE V1"
        if let s = c.snrDb { comment += ", SNR \(snrText(s)) dB" }
        var r = ""
        r += adifField("CALL", c.callsign)
        r += adifField("QSO_DATE", utcString(c.timeUTC, "yyyyMMdd"))
        r += adifField("TIME_ON", utcString(c.timeUTC, "HHmmss"))
        if c.frequencyHz > 0 {
            r += adifField("FREQ", String(format: "%.6f", Double(c.frequencyHz) / 1_000_000))
        }
        r += adifField("BAND", c.band.replacingOccurrences(of: " ", with: ""))   // "20 m" → "20m"
        r += adifField("MODE", "DIGITALVOICE")
        r += adifField("SUBMODE", "FREEDV")
        r += adifField("RST_SENT", c.rstSent)
        r += adifField("RST_RCVD", c.rstRcvd)
        r += adifField("GRIDSQUARE", c.theirGrid)
        r += adifField("NAME", c.name)
        r += adifField("COMMENT", comment)
        r += adifField("NOTES", c.notes)
        r += adifField("STATION_CALLSIGN", c.myCallsign)
        r += adifField("MY_GRIDSQUARE", c.myGrid)
        out += r + "<EOR>\n"
    }
    return out
}

// MARK: - CSV

private func csvCell(_ s: String) -> String {
    if s.contains(",") || s.contains("\"") || s.contains("\n") {
        return "\"" + s.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
    return s
}

func makeCSV(_ list: [LogContact]) -> String {
    let header = ["date_utc", "time_utc", "callsign", "frequency_mhz", "band", "sideband", "mode",
                  "snr_db", "rst_sent", "rst_rcvd", "their_grid", "name", "notes", "my_callsign", "my_grid"]
    var lines = [header.joined(separator: ",")]
    for c in list {
        let cells = [
            utcString(c.timeUTC, "yyyy-MM-dd"),
            utcString(c.timeUTC, "HH:mm:ss"),
            c.callsign,
            c.frequencyHz > 0 ? String(format: "%.6f", Double(c.frequencyHz) / 1_000_000) : "",
            c.band,
            c.sideband,
            "FreeDV RADE V1",
            snrText(c.snrDb),
            c.rstSent,
            c.rstRcvd,
            c.theirGrid,
            c.name,
            c.notes,
            c.myCallsign,
            c.myGrid,
        ]
        lines.append(cells.map(csvCell).joined(separator: ","))
    }
    return lines.joined(separator: "\n") + "\n"
}

// MARK: - File

/// Writes the export to a temporary file, e.g. "SkipZoneComms_W6SAL_2026-11-25_week.adi".
func writeExportFile(format: ExportFormat, range: ExportRange, contacts: [LogContact]) -> URL? {
    let call = (UserDefaults.standard.string(forKey: "stationCallsign") ?? "").uppercased()
        .replacingOccurrences(of: "/", with: "-")
    let name = "SkipZoneComms_\(call.isEmpty ? "log" : call)_\(utcString(Date(), "yyyy-MM-dd"))_\(range.fileTag).\(format.fileExtension)"
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
    let text = format == .adif ? makeADIF(contacts) : makeCSV(contacts)
    do {
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url
    } catch {
        return nil
    }
}

// MARK: - Export screen

struct LogExportView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var format: ExportFormat = .adif
    @State private var range: ExportRange = .week
    @State private var fileURL: URL? = nil
    @State private var all: [LogContact] = []

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Format", selection: $format) {
                        ForEach(ExportFormat.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Text(format.blurb).font(.footnote).foregroundStyle(.secondary)
                } header: {
                    Text("Format")
                }

                Section("Range") {
                    Picker("Range", selection: $range) {
                        ForEach(ExportRange.allCases) { r in
                            HStack {
                                Text(r.rawValue)
                                Spacer()
                                Text("\(contactsIn(r, from: all).count)")
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                            .tag(r)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section {
                    if let fileURL, selectedCount > 0 {
                        // CHANGED 2026-11-25 (Sal): pre-filled subject + message (Mail uses both)
                        ShareLink(item: fileURL,
                                  subject: Text(shareSubject),
                                  message: Text(shareMessage)) {
                            Label("Share \(selectedCount) contact\(selectedCount == 1 ? "" : "s")",
                                  systemImage: "square.and.arrow.up")
                                .bold()
                        }
                    } else {
                        Text("No contacts in this range.").foregroundStyle(.secondary)
                    }
                } footer: {
                    Text("Share to Mail, Files, AirDrop or Messages. Times in the file are always UTC. ADIF uses mode DIGITALVOICE, submode FREEDV, with \"RADE V1\" in the comment.")
                }
            }
            .navigationTitle("Export log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { all = loadContacts() }
            // Rebuild the file whenever the format or range changes.
            .task(id: "\(format.rawValue)-\(range.rawValue)-\(all.count)") {
                fileURL = writeExportFile(format: format, range: range,
                                          contacts: contactsIn(range, from: all))
            }
        }
    }

    private var selectedCount: Int { contactsIn(range, from: all).count }

    // ADDED 2026-11-25 (Sal): email subject + body text for the share sheet.

    private var myCall: String {
        (UserDefaults.standard.string(forKey: "stationCallsign") ?? "").uppercased()
    }

    /// "SkipZone Comms log: W6SAL, 9 contacts (last week, ADIF)"
    private var shareSubject: String {
        let who = myCall.isEmpty ? "" : " \(myCall),"
        let n = selectedCount
        return "SkipZone Comms log:\(who) \(n) contact\(n == 1 ? "" : "s") (\(range.rawValue.lowercased()), \(format.rawValue))"
    }

    /// "ADIF export of 9 FreeDV RADE contacts from Nov 18, 2026 to Nov 25, 2026 (UTC). ..."
    private var shareMessage: String {
        let list = contactsIn(range, from: all)
        let n = list.count
        var text = "\(format.rawValue) export of \(n) FreeDV RADE contact\(n == 1 ? "" : "s")"
        if let first = list.first?.timeUTC, let last = list.last?.timeUTC {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.timeZone = TimeZone(identifier: "UTC")
            f.dateFormat = "MMM d, yyyy"
            let a = f.string(from: first)
            let b = f.string(from: last)
            text += a == b ? " on \(a) (UTC)" : " from \(a) to \(b) (UTC)"
        }
        text += ". Station \(myCall.isEmpty ? "(no callsign set)" : myCall). Sent from SkipZone Comms."
        return text
    }
}
