//
//  CallsignLookup.swift
//  SkipZone Comms: online name/location lookup for a callsign (feature D7b).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Order: 30-day cache on the iPhone → callook.info (US calls, free, no account, FCC data)
//         → HamQTH (worldwide, free account; password in the Keychain).
//  Only name and city/state/region are kept. Street addresses are never stored or shown.
//
//  APIs (written from long-standing docs; web fetch was unavailable to re-check, 2026-11-25):
//   - callook:  GET https://callook.info/<CALL>/json  → status, name, address.line2 ("CITY, ST 12345"),
//               location.gridsquare / latitude / longitude.  https://callook.info/api_reference.php
//   - HamQTH:   GET https://www.hamqth.com/xml.php?u=<user>&p=<pass> → <session_id> (about 1 hour)
//               GET https://www.hamqth.com/xml.php?id=<session>&callsign=<CALL>&prg=SkipZoneComms
//               → <search> with <nick>, <adr_name>, <qth>, <country>, <grid>, <us_state>...
//               Apps using HamQTH data should say so ("Data provided by HamQTH.com").
//               https://www.hamqth.com/developers.php
//  The XML is read with small text matches instead of Apple's XMLParser (which needs a class).
//  Free functions + plain structs. Python analogy: requests.get + a dict cache saved to JSON.
//

import Foundation

// MARK: - Settings keys

let kCallsignLookupOn = "callsignLookupOn"     // Bool, default on
let kHamQTHUsername = "hamqthUsername"         // not secret; the password is in the Keychain
let hamqthKeychainAccount = "hamqth"

// MARK: - Result

nonisolated struct CallsignInfo: Codable, Sendable {
    var callsign: String
    var name = ""            // "Peter" or "Salvatore P Mancuso"
    var location = ""        // "San Jose, CA" / "Melbourne"
    var country = ""
    var grid = ""
    var latitude: Double? = nil
    var longitude: Double? = nil
    var source = ""          // "callook", "HamQTH", or "" (looked up, nothing found)
    var fetched = Date()
}

// MARK: - Cache (main actor only, like the UI)

private var lookupCache: [String: CallsignInfo]? = nil
private var lookupsInFlight: Set<String> = []
private var hamqthSessionID: String? = nil
private var hamqthSessionTime = Date.distantPast

private let cacheDays: Double = 30
private let notFoundRetryDays: Double = 1

private func lookupCacheURL() -> URL {
    FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("callsign-lookup-cache.json")
}

private func cacheDict() -> [String: CallsignInfo] {
    if let c = lookupCache { return c }
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    let loaded = (try? Data(contentsOf: lookupCacheURL()))
        .flatMap { try? decoder.decode([String: CallsignInfo].self, from: $0) } ?? [:]
    lookupCache = loaded
    return loaded
}

private func storeInCache(_ info: CallsignInfo) {
    var c = cacheDict()
    c[info.callsign] = info
    lookupCache = c
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    if let data = try? encoder.encode(c) { try? data.write(to: lookupCacheURL(), options: .atomic) }
}

/// The home callsign to look up: "VE3/W6SAL" or "W6SAL/P" → "W6SAL" (the longest part).
func lookupBaseCall(_ callsign: String) -> String {
    let parts = callsign.uppercased().split(separator: "/").map(String.init)
    return parts.max(by: { $0.count < $1.count }) ?? callsign.uppercased()
}

/// What we already know (instant; used by the screens). nil if never looked up or empty.
func cachedCallsignInfo(_ callsign: String) -> CallsignInfo? {
    guard let info = cacheDict()[lookupBaseCall(callsign)], !info.source.isEmpty else { return nil }
    return info
}

// MARK: - Lookup

/// Looks up a callsign if lookups are on and the cache is stale. Safe to call often.
@discardableResult
func lookupCallsign(_ callsign: String) async -> CallsignInfo? {
    let call = lookupBaseCall(callsign)
    guard !call.isEmpty, UserDefaults.standard.object(forKey: kCallsignLookupOn) as? Bool ?? true else {
        return cachedCallsignInfo(call)
    }
    if let hit = cacheDict()[call] {
        let age = Date().timeIntervalSince(hit.fetched) / 86_400
        if age < (hit.source.isEmpty ? notFoundRetryDays : cacheDays) { return hit.source.isEmpty ? nil : hit }
    }
    guard !lookupsInFlight.contains(call) else { return cachedCallsignInfo(call) }
    lookupsInFlight.insert(call)
    defer { lookupsInFlight.remove(call) }

    var found: CallsignInfo? = nil
    let usCodes: Set<String> = ["US", "PR", "VI", "GU", "AS", "MP", "UM"]
    if let code = callsignCountry(call)?.code, usCodes.contains(code) {
        found = await lookupCallook(call)
    }
    if found == nil {
        found = await lookupHamQTH(call)
    }
    if let found {
        storeInCache(found)
        return found
    }
    storeInCache(CallsignInfo(callsign: call))   // remember "nothing found" for a day
    return nil
}

// MARK: callook.info (US)

private func lookupCallook(_ call: String) async -> CallsignInfo? {
    guard let url = URL(string: "https://callook.info/\(call)/json"),
          let response = try? await URLSession.shared.data(from: url),
          let json = try? JSONSerialization.jsonObject(with: response.0) as? [String: Any],
          (json["status"] as? String) == "VALID" else { return nil }
    var info = CallsignInfo(callsign: call, source: "callook")
    info.name = titleCase(json["name"] as? String ?? "")
    if let address = json["address"] as? [String: Any] {
        info.location = cityState(fromLine2: address["line2"] as? String ?? "")   // line1 (street) is ignored
    }
    info.country = "United States"
    if let loc = json["location"] as? [String: Any] {
        info.grid = loc["gridsquare"] as? String ?? ""
        info.latitude = Double(loc["latitude"] as? String ?? "")
        info.longitude = Double(loc["longitude"] as? String ?? "")
    }
    return info
}

/// "SAN JOSE, CA 95125" → "San Jose, CA"
private func cityState(fromLine2 line: String) -> String {
    let noZip = line.replacingOccurrences(of: #"\s+\d{5}(-\d{4})?\s*$"#, with: "", options: .regularExpression)
    let parts = noZip.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
    guard let city = parts.first, !city.isEmpty else { return "" }
    let state = parts.count > 1 ? ", " + parts[1].uppercased() : ""
    return titleCase(city) + state
}

private func titleCase(_ s: String) -> String {
    s.lowercased().capitalized
}

// MARK: HamQTH (worldwide)

/// Logs in if needed; returns a session id or nil (no account, wrong password, offline).
func hamqthSession(forceNew: Bool = false) async -> (id: String?, error: String?) {
    if !forceNew, let id = hamqthSessionID, Date().timeIntervalSince(hamqthSessionTime) < 50 * 60 {
        return (id, nil)
    }
    let user = UserDefaults.standard.string(forKey: kHamQTHUsername) ?? ""
    guard !user.isEmpty, let pass = keychainReadPassword(account: hamqthKeychainAccount), !pass.isEmpty else {
        return (nil, "No HamQTH login saved.")
    }
    guard let url = hamqthURL([("u", user), ("p", pass)]),
          let response = try? await URLSession.shared.data(from: url),
          let xml = String(data: response.0, encoding: .utf8) else {
        return (nil, "Couldn't reach HamQTH.")
    }
    if let id = xmlTag("session_id", in: xml), !id.isEmpty {
        hamqthSessionID = id
        hamqthSessionTime = Date()
        return (id, nil)
    }
    return (nil, xmlTag("error", in: xml) ?? "HamQTH login failed.")
}

private func lookupHamQTH(_ call: String, retried: Bool = false) async -> CallsignInfo? {
    guard let id = await hamqthSession().id,
          let url = hamqthURL([("id", id), ("callsign", call), ("prg", "SkipZoneComms")]),
          let response = try? await URLSession.shared.data(from: url),
          let xml = String(data: response.0, encoding: .utf8) else { return nil }
    if let err = xmlTag("error", in: xml) {
        // An expired session gets one fresh login and retry.
        if !retried, err.lowercased().contains("session") {
            hamqthSessionID = nil
            return await lookupHamQTH(call, retried: true)
        }
        return nil
    }
    guard let search = xmlTag("search", in: xml) else { return nil }
    var info = CallsignInfo(callsign: call, source: "HamQTH")
    let nick = xmlTag("nick", in: search) ?? ""
    
    info.name = nick.isEmpty ? (xmlTag("adr_name", in: search) ?? "") : nick
    let qth = xmlTag("qth", in: search) ?? xmlTag("adr_city", in: search) ?? ""
    let state = xmlTag("us_state", in: search) ?? ""
    info.location = state.isEmpty ? qth : (qth.isEmpty ? state : "\(qth), \(state)")
    info.country = xmlTag("country", in: search) ?? ""
    info.grid = xmlTag("grid", in: search) ?? ""
    info.latitude = Double(xmlTag("latitude", in: search) ?? "")
    info.longitude = Double(xmlTag("longitude", in: search) ?? "")
    return info
}

/// Builds the HamQTH URL with safe query encoding ("+" in a password must be %2B).
private func hamqthURL(_ items: [(String, String)]) -> URL? {
    // FIX 2026-11-25: use a non-optional copy so Swift doesn't see overlapping access to `c`.
    guard var c = URLComponents(string: "https://www.hamqth.com/xml.php") else { return nil }
    c.queryItems = items.map { URLQueryItem(name: $0.0, value: $0.1) }
    let encoded = c.percentEncodedQuery ?? ""
    c.percentEncodedQuery = encoded.replacingOccurrences(of: "+", with: "%2B")
    return c.url
}

/// Text inside the first <tag>...</tag>, with the common XML escapes undone.
private func xmlTag(_ tag: String, in xml: String) -> String? {
    guard let open = xml.range(of: "<\(tag)>"),
          let close = xml.range(of: "</\(tag)>", range: open.upperBound..<xml.endIndex) else { return nil }
    let raw = String(xml[open.upperBound..<close.lowerBound])
    return raw
        .replacingOccurrences(of: "&lt;", with: "<")
        .replacingOccurrences(of: "&gt;", with: ">")
        .replacingOccurrences(of: "&quot;", with: "\"")
        .replacingOccurrences(of: "&apos;", with: "'")
        .replacingOccurrences(of: "&amp;", with: "&")
        .trimmingCharacters(in: .whitespacesAndNewlines)
}

// MARK: - Bearing (for the callsign info screen)

/// Initial great-circle bearing from grid a to grid b, 0-360 degrees.
func bearingDegrees(fromGrid a: String, toGrid b: String) -> Double? {
    guard let p = gridCenter(a), let q = gridCenter(b) else { return nil }
    let lat1 = p.latitude * .pi / 180, lat2 = q.latitude * .pi / 180
    let dLon = (q.longitude - p.longitude) * .pi / 180
    let y = sin(dLon) * cos(lat2)
    let x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon)
    let deg = atan2(y, x) * 180 / .pi
    return (deg + 360).truncatingRemainder(dividingBy: 360)
}

/// 240 → "SW"
func compassPoint(_ degrees: Double) -> String {
    let points = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
    return points[Int((degrees / 45).rounded()) % 8]
}
