//
//  CallsignCountry.swift
//  SkipZone Comms: callsign → country (DXCC entity) + flag, offline (feature D7a).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Data: cty.dat (bundled in the app), the Amateur Radio Country Files by
//  Jim Reisert, AD1C, https://www.country-files.com , used with his permission (per Sal, 2026-11-25).
//
//  cty.dat format (https://www.country-files.com/cty/backup/format.htm):
//   Entity line:  Name: CQ: ITU: Continent: Lat: Lon(+West): TZ: PrimaryPrefix:
//   Alias lines:  comma-separated prefixes, ending with ";". "=CALL" means an exact callsign.
//                 Overrides like (cq) [itu] <lat/lon> {cont} ~tz~ may follow an alias.
//   A "*" before the primary prefix marks a WAE-only entity (fine for flags).
//
//  Flags come from a small table mapping each entity's primary prefix to an ISO country code;
//  iOS draws the flag emoji itself (no image files). Entities with no flag show 🌐.
//  Free functions + plain structs. Python analogy: parse a text file into two dicts, then
//  "longest matching prefix wins".
//

import Foundation

nonisolated struct CtyEntity: Sendable {
    let name: String        // "Australia", "European Russia"
    let primary: String     // "VK", "UA" (without the "*")
    let continent: String   // "OC", "EU"...
    let latitude: Double
    let longitude: Double   // converted to +East (cty.dat stores +West)
}

nonisolated struct CtyTable: Sendable {
    var entities: [CtyEntity] = []
    var prefixes: [String: Int] = [:]   // "VK" → entity index
    var exact: [String: Int] = [:]      // "=VK9XX" style full callsigns
    var maxPrefixLength = 0
}

/// Loaded once, the first time it's used (Swift globals are lazy and thread-safe).
nonisolated let ctyTable: CtyTable = loadCtyTable()

nonisolated func loadCtyTable() -> CtyTable {
    guard let url = Bundle.main.url(forResource: "cty", withExtension: "dat"),
          let text = try? String(contentsOf: url, encoding: .isoLatin1) else { return CtyTable() }
    return parseCty(text)
}

nonisolated func parseCty(_ text: String) -> CtyTable {
    var t = CtyTable()
    var current = -1
    for line in text.components(separatedBy: .newlines) where !line.isEmpty {
        if !line.hasPrefix(" ") && !line.hasPrefix("\t") {
            // Entity line
            let f = line.split(separator: ":", omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            guard f.count >= 8 else { continue }
            var primary = f[7]
            if primary.hasPrefix("*") { primary.removeFirst() }
            t.entities.append(CtyEntity(name: f[0], primary: primary, continent: f[3],
                                        latitude: Double(f[4]) ?? 0,
                                        longitude: -(Double(f[5]) ?? 0)))
            current = t.entities.count - 1
        } else if current >= 0 {
            // Alias line(s)
            for token in line.split(separator: ",") {
                var a = token.trimmingCharacters(in: .whitespaces)
                if a.hasSuffix(";") { a.removeLast() }
                if let cut = a.firstIndex(where: { "([<{~".contains($0) }) { a = String(a[..<cut]) }
                guard !a.isEmpty else { continue }
                if a.hasPrefix("=") {
                    t.exact[String(a.dropFirst())] = current
                } else {
                    t.prefixes[a] = current
                    t.maxPrefixLength = max(t.maxPrefixLength, a.count)
                }
            }
        }
    }
    return t
}

/// The part of a callsign that tells you where it is: "VE3/W6SAL" → "VE3", "W6SAL/P" → "W6SAL".
nonisolated func callsignLocationPart(_ call: String) -> String {
    let parts = call.split(separator: "/").map(String.init)
    let ignore: Set<String> = ["P", "M", "MM", "AM", "QRP", "A", "R", "LH", "B"]
    let kept = parts.filter { p in
        !ignore.contains(p) && !(p.count == 1 && (p.first?.isNumber ?? false))
    }
    guard kept.count > 1 else { return kept.first ?? call }
    return kept.min(by: { $0.count < $1.count }) ?? call   // the shorter part is the location prefix
}

/// DXCC entity for a callsign, or nil if unknown (or cty.dat isn't bundled).
nonisolated func ctyEntity(for callsign: String) -> CtyEntity? {
    let t = ctyTable
    let call = callsign.uppercased().trimmingCharacters(in: .whitespaces)
    guard !call.isEmpty, !t.entities.isEmpty else { return nil }
    if let i = t.exact[call] { return t.entities[i] }
    let base = callsignLocationPart(call)
    if let i = t.exact[base] { return t.entities[i] }
    var n = min(base.count, t.maxPrefixLength)
    while n > 0 {
        if let i = t.prefixes[String(base.prefix(n))] { return t.entities[i] }
        n -= 1
    }
    return nil
}

// MARK: - Flags

nonisolated struct CallsignCountry: Sendable {
    let flag: String    // "🇦🇺" (or 🌐)
    let code: String    // "AU", "ENG", or the DXCC prefix when there's no ISO code
    let name: String    // cty.dat entity name, e.g. "Australia"
}

nonisolated func callsignCountry(_ callsign: String) -> CallsignCountry? {
    guard let e = ctyEntity(for: callsign) else { return nil }
    if let iso = dxccPrimaryToISO[e.primary] {
        let code = iso.hasPrefix("GB-") ? String(iso.dropFirst(3)) : iso
        return CallsignCountry(flag: flagEmoji(isoCode: iso), code: code, name: e.name)
    }
    return CallsignCountry(flag: "🌐", code: e.primary, name: e.name)
}

/// "🇦🇺 " for a callsign, or "" if unknown. Handy in front of a callsign in a list.
nonisolated func flagPrefix(_ callsign: String) -> String {
    guard let c = callsignCountry(callsign) else { return "" }
    return c.flag + " "
}

/// ISO 3166 two-letter code → flag emoji (regional indicator letters). England, Scotland and
/// Wales use their own tag-sequence flags.
nonisolated func flagEmoji(isoCode: String) -> String {
    switch isoCode {
    case "GB-ENG": return "\u{1F3F4}\u{E0067}\u{E0062}\u{E0065}\u{E006E}\u{E0067}\u{E007F}"
    case "GB-SCT": return "\u{1F3F4}\u{E0067}\u{E0062}\u{E0073}\u{E0063}\u{E0074}\u{E007F}"
    case "GB-WLS": return "\u{1F3F4}\u{E0067}\u{E0062}\u{E0077}\u{E006C}\u{E0073}\u{E007F}"
    default:
        let letters = isoCode.uppercased().unicodeScalars
        guard letters.count == 2, letters.allSatisfy({ $0.value >= 65 && $0.value <= 90 }) else { return "🌐" }
        var s = ""
        for l in letters {
            if let r = Unicode.Scalar(0x1F1E6 + l.value - 65) { s.unicodeScalars.append(r) }
        }
        return s
    }
}

/// cty.dat primary prefix → ISO country code for the flag. Built 2026-11-25 from the 346
/// entities in Sal's copy of cty.dat. Entities left out (no country flag) show 🌐:
/// 1A Sov Mil Order of Malta, 1S Spratly Islands, BS7 Scarborough Reef.
nonisolated let dxccPrimaryToISO: [String: String] = [
    "3A": "MC", "3B6": "MU", "3B8": "MU", "3B9": "MU", "3C": "GQ", "3C0": "GQ",
    "3D2": "FJ", "3D2/c": "FJ", "3D2/r": "FJ", "3DA": "SZ", "3V": "TN", "3W": "VN", "3X": "GN",
    "3Y/b": "BV", "3Y/p": "NO", "4J": "AZ", "4L": "GE", "4O": "ME", "4S": "LK",
    "4U1I": "UN", "4U1U": "UN", "4U1V": "UN", "4W": "TL", "4X": "IL", "5A": "LY", "5B": "CY",
    "5H": "TZ", "5N": "NG", "5R": "MG", "5T": "MR", "5U": "NE", "5V": "TG", "5W": "WS",
    "5X": "UG", "5Z": "KE", "6W": "SN", "6Y": "JM", "7O": "YE", "7P": "LS", "7Q": "MW",
    "7X": "DZ", "8P": "BB", "8Q": "MV", "8R": "GY", "9A": "HR", "9G": "GH", "9H": "MT",
    "9J": "ZM", "9K": "KW", "9L": "SL", "9M2": "MY", "9M6": "MY", "9N": "NP", "9Q": "CD",
    "9U": "BI", "9V": "SG", "9X": "RW", "9Y": "TT",
    "A2": "BW", "A3": "TO", "A4": "OM", "A5": "BT", "A6": "AE", "A7": "QA", "A9": "BH", "AP": "PK",
    "BV": "TW", "BV9P": "TW", "BY": "CN",
    "C2": "NR", "C3": "AD", "C5": "GM", "C6": "BS", "C9": "MZ",
    "CE": "CL", "CE0X": "CL", "CE0Y": "CL", "CE0Z": "CL", "CE9": "AQ",
    "CM": "CU", "CN": "MA", "CP": "BO", "CT": "PT", "CT3": "PT", "CU": "PT", "CX": "UY",
    "CY0": "CA", "CY9": "CA",
    "D2": "AO", "D4": "CV", "D6": "KM", "DL": "DE", "DU": "PH",
    "E3": "ER", "E4": "PS", "E5/n": "CK", "E5/s": "CK", "E6": "NU", "E7": "BA",
    "EA": "ES", "EA6": "ES", "EA8": "IC", "EA9": "EA", "EI": "IE", "EK": "AM", "EL": "LR",
    "EP": "IR", "ER": "MD", "ES": "EE", "ET": "ET", "EU": "BY", "EX": "KG", "EY": "TJ", "EZ": "TM",
    "F": "FR", "FG": "GP", "FH": "YT", "FJ": "BL", "FK": "NC", "FK/c": "NC", "FM": "MQ",
    "FO": "PF", "FO/a": "PF", "FO/c": "CP", "FO/m": "PF", "FP": "PM", "FR": "RE", "FS": "MF",
    "FT/g": "TF", "FT/j": "TF", "FT/t": "TF", "FT/w": "TF", "FT/x": "TF", "FT/z": "TF",
    "FW": "WF", "FY": "GF",
    "G": "GB-ENG", "GD": "IM", "GI": "GB", "GJ": "JE", "GM": "GB-SCT", "GM/s": "GB-SCT",
    "GU": "GG", "GW": "GB-WLS",
    "H4": "SB", "H40": "SB", "HA": "HU", "HB": "CH", "HB0": "LI", "HC": "EC", "HC8": "EC",
    "HH": "HT", "HI": "DO", "HK": "CO", "HK0/a": "CO", "HK0/m": "CO", "HL": "KR", "HP": "PA",
    "HR": "HN", "HS": "TH", "HV": "VA", "HZ": "SA",
    "I": "IT", "IG9": "IT", "IS": "IT", "IT9": "IT",
    "J2": "DJ", "J3": "GD", "J5": "GW", "J6": "LC", "J7": "DM", "J8": "VC",
    "JA": "JP", "JD/m": "JP", "JD/o": "JP", "JT": "MN", "JW": "SJ", "JW/b": "SJ", "JX": "SJ", "JY": "JO",
    "K": "US", "KG4": "US", "KH0": "MP", "KH1": "UM", "KH2": "GU", "KH3": "UM", "KH4": "UM",
    "KH5": "UM", "KH6": "US", "KH7K": "US", "KH8": "AS", "KH8/s": "AS", "KH9": "UM", "KL": "US",
    "KP1": "UM", "KP2": "VI", "KP4": "PR", "KP5": "PR",
    "LA": "NO", "LU": "AR", "LX": "LU", "LY": "LT", "LZ": "BG",
    "OA": "PE", "OD": "LB", "OE": "AT", "OH": "FI", "OH0": "AX", "OJ0": "AX", "OK": "CZ",
    "OM": "SK", "ON": "BE", "OX": "GL", "OY": "FO", "OZ": "DK",
    "P2": "PG", "P4": "AW", "P5": "KP", "PA": "NL", "PJ2": "CW", "PJ4": "BQ", "PJ5": "BQ", "PJ7": "SX",
    "PY": "BR", "PY0F": "BR", "PY0S": "BR", "PY0T": "BR", "PZ": "SR",
    "R1FJ": "RU",
    "S0": "EH", "S2": "BD", "S5": "SI", "S7": "SC", "S9": "ST", "SM": "SE", "SP": "PL",
    "ST": "SD", "SU": "EG", "SV": "GR", "SV/a": "GR", "SV5": "GR", "SV9": "GR",
    "T2": "TV", "T30": "KI", "T31": "KI", "T32": "KI", "T33": "KI", "T5": "SO", "T7": "SM",
    "T8": "PW", "TA": "TR", "TA1": "TR", "TF": "IS", "TG": "GT", "TI": "CR", "TI9": "CR",
    "TJ": "CM", "TK": "FR", "TL": "CF", "TN": "CG", "TR": "GA", "TT": "TD", "TU": "CI",
    "TY": "BJ", "TZ": "ML",
    "UA": "RU", "UA2": "RU", "UA9": "RU", "UK": "UZ", "UN": "KZ", "UR": "UA",
    "V2": "AG", "V3": "BZ", "V4": "KN", "V5": "NA", "V6": "FM", "V7": "MH", "V8": "BN",
    "VE": "CA", "VK": "AU", "VK0H": "HM", "VK0M": "AU", "VK9C": "CC", "VK9L": "AU", "VK9M": "AU",
    "VK9N": "NF", "VK9W": "AU", "VK9X": "CX",
    "VP2E": "AI", "VP2M": "MS", "VP2V": "VG", "VP5": "TC", "VP6": "PN", "VP6/d": "PN",
    "VP8": "FK", "VP8/g": "GS", "VP8/h": "AQ", "VP8/o": "AQ", "VP8/s": "GS", "VP9": "BM",
    "VQ9": "IO", "VR": "HK", "VU": "IN", "VU4": "IN", "VU7": "IN",
    "XE": "MX", "XF4": "MX", "XT": "BF", "XU": "KH", "XW": "LA", "XX9": "MO", "XZ": "MM",
    "YA": "AF", "YB": "ID", "YI": "IQ", "YJ": "VU", "YK": "SY", "YL": "LV", "YN": "NI",
    "YO": "RO", "YS": "SV", "YU": "RS", "YV": "VE", "YV0": "VE",
    "Z2": "ZW", "Z3": "MK", "Z6": "XK", "Z8": "SS",
    "ZA": "AL", "ZB": "GI", "ZC4": "GB", "ZD7": "SH", "ZD8": "AC", "ZD9": "TA", "ZF": "KY",
    "ZK3": "TK", "ZL": "NZ", "ZL7": "NZ", "ZL8": "NZ", "ZL9": "NZ", "ZP": "PY", "ZS": "ZA", "ZS8": "ZA",
]
