//
//  Maidenhead.swift
//  SkipZone Comms: Maidenhead grid squares (e.g. CM97 / CM97bg) from GPS.
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Python analogy: plain functions, like a tiny maidenhead.py module.
//  Grid math: field = 20° x 10° (letters A-R), square = 2° x 1° (digits),
//  subsquare = 5' x 2.5' (letters a-x).
//

import Foundation
import CoreLocation

/// Latitude/longitude → 4- or 6-character grid square ("CM97" or "CM97bg").
nonisolated func maidenheadGrid(latitude: Double, longitude: Double, characters: Int = 6) -> String {
    let lon = min(max(longitude + 180, 0), 359.999999)
    let lat = min(max(latitude + 90, 0), 179.999999)

    func letter(_ base: UInt8, _ index: Int) -> String {
        String(Character(UnicodeScalar(base + UInt8(index))))
    }

    var grid = letter(65, Int(lon / 20)) + letter(65, Int(lat / 10))                  // "CM"
    grid += String(Int(lon.truncatingRemainder(dividingBy: 20) / 2))                  // "9"
    grid += String(Int(lat.truncatingRemainder(dividingBy: 10)))                      // "7"
    if characters >= 6 {
        grid += letter(97, Int(lon.truncatingRemainder(dividingBy: 2) * 12))          // "b"
        grid += letter(97, Int(lat.truncatingRemainder(dividingBy: 1) * 24))          // "g"
    }
    return grid
}

/// True for "CM97" or "CM97bg" (any letter case).
nonisolated func isValidGrid(_ grid: String) -> Bool {
    let g = Array(grid.uppercased())
    guard g.count == 4 || g.count == 6 else { return false }
    let field: ClosedRange<Character> = "A"..."R"
    let sub: ClosedRange<Character> = "A"..."X"
    guard field.contains(g[0]), field.contains(g[1]), g[2].isNumber, g[3].isNumber else { return false }
    if g.count == 6 {
        guard sub.contains(g[4]), sub.contains(g[5]) else { return false }
    }
    return true
}

/// Standard spelling: field upper case, subsquare lower case ("cm97BG" → "CM97bg").
nonisolated func normalizedGrid(_ grid: String) -> String {
    let t = grid.trimmingCharacters(in: .whitespaces)
    guard t.count >= 4 else { return t.uppercased() }
    let head = t.prefix(4).uppercased()
    let tail = t.dropFirst(4).lowercased()
    return head + tail
}

enum GridLookupError: Error {
    case denied
    case unavailable
}

/// Ask iOS for one location fix and turn it into a grid square. Only the grid is kept.
/// Uses Apple's async location updates (iOS 18), so no delegate class is needed.
func currentGridFromGPS(characters: Int) async throws -> String {
    let session = CLServiceSession(authorization: .whenInUse)
    defer { session.invalidate() }
    for try await update in CLLocationUpdate.liveUpdates() {
        if update.authorizationDenied || update.authorizationDeniedGlobally {
            throw GridLookupError.denied
        }
        if let loc = update.location {
            return maidenheadGrid(latitude: loc.coordinate.latitude,
                                  longitude: loc.coordinate.longitude,
                                  characters: characters)
        }
    }
    throw GridLookupError.unavailable
}
