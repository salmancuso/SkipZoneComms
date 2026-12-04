//
//  DisplayFormat.swift
//  SkipZone Comms: shared time and distance formatting (feature D2).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Two settings (Station tab > Display), saved in UserDefaults like the others:
//   - "timeShowUTC"  : false = local time (default), true = UTC
//   - "unitsMetric"  : false = imperial / miles (default), true = metric / km
//  Exports (ADIF, coming in D6) always use UTC, whatever this setting says.
//  Free functions only. Python analogy: a small utils.py of format helpers.
//

import Foundation

// MARK: - Setting keys (used with @AppStorage in the views)

let kTimeShowUTC = "timeShowUTC"
let kUnitsMetric = "unitsMetric"

// MARK: - Time

/// FreeDV Reporter sends times like "2026-11-25T20:27:16.001967+00:00".
/// Apple's ISO 8601 parser can choke on 6-digit fractions, so drop the fraction first.
func parseReporterTime(_ s: String) -> Date? {
    let trimmed = s.replacingOccurrences(of: #"\.\d+"#, with: "", options: .regularExpression)
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime]
    return f.date(from: trimmed)
}

/// Local: "12:27 PM" today, "Nov 24, 12:27 PM" on other days.
/// UTC:   "20:27Z" today, "24 Nov 20:27Z" on other days (ham style, 24-hour).
func formatClock(_ date: Date, utc: Bool) -> String {
    let f = DateFormatter()
    if utc {
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        f.dateFormat = cal.isDate(date, inSameDayAs: Date()) ? "HH:mm'Z'" : "d MMM HH:mm'Z'"
    } else {
        f.timeZone = .current
        f.dateStyle = Calendar.current.isDateInToday(date) ? .none : .medium
        f.timeStyle = .short
    }
    return f.string(from: date)
}

/// ADDED 2026-12-03 (Sal, polish #5): time only, for lists that already show the day ("19:26", "7:26 PM", "03:26Z").
func formatTimeOnly(_ date: Date, utc: Bool) -> String {
    let f = DateFormatter()
    if utc {
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "HH:mm'Z'"
    } else {
        f.timeZone = .current
        f.dateStyle = .none
        f.timeStyle = .short
    }
    return f.string(from: date)
}

/// Reporter time string → display text. Falls back to the raw text if it can't be read.
func formatReporterTime(_ s: String, utc: Bool) -> String {
    guard let d = parseReporterTime(s) else { return s }
    return formatClock(d, utc: utc)
}

// MARK: - Distance

/// "7,850 mi" or "12,634 km" (no decimals, with thousands separators).
func formatDistance(meters: Double, metric: Bool) -> String {
    let value = metric ? meters / 1000 : meters / 1609.344
    let number = value.formatted(.number.precision(.fractionLength(0)))
    return number + (metric ? " km" : " mi")
}
