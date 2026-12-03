//
//  CallsignInfoView.swift
//  SkipZone Comms: "who is this?" sheet when you tap the Last heard card (feature D7b,
//  Direction A v2 mockup "Callsign info").
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//

import SwiftUI

struct CallsignInfoTarget: Identifiable {
    let id = UUID()
    let callsign: String
    let snrDb: Float
    let time: Date?
}

struct CallsignInfoView: View {
    let target: CallsignInfoTarget
    @AppStorage("stationGrid") private var myGrid = ""
    @AppStorage(kTimeShowUTC) private var timeShowUTC = false
    @AppStorage(kUnitsMetric) private var unitsMetric = false
    @State private var info: CallsignInfo? = nil
    @State private var looking = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(target.callsign)
                            .font(.system(size: 40, weight: .bold, design: .monospaced))
                            .foregroundStyle(.orange)
                        if let name = info?.name, !name.isEmpty {
                            Text(name).font(.title3.weight(.semibold))
                        }
                        if let country = callsignCountry(target.callsign) {
                            Text("\(country.flag) \(placeLine(country: country.name))")
                                .foregroundStyle(.secondary)
                        }
                        if looking {
                            Label("Looking up…", systemImage: "magnifyingglass").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    LabeledContent("Grid", value: grid.isEmpty ? "--" : grid)
                    LabeledContent("Distance", value: distanceText)
                    LabeledContent("Signal (SNR)", value: String(format: "%+.0f dB", Double(target.snrDb)))
                    LabeledContent("Last heard", value: target.time.map { formatClock($0, utc: timeShowUTC) } ?? "--")
                }

                Section {
                    if let url = URL(string: "https://www.qrz.com/db/\(lookupBaseCall(target.callsign))") {
                        Link(destination: url) {
                            Label("Open on QRZ.com", systemImage: "safari")
                        }
                    }
                } footer: {
                    Text(sourceLine)
                }
            }
            .navigationTitle("Callsign")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                info = cachedCallsignInfo(target.callsign)
                if info == nil {
                    looking = true
                    info = await lookupCallsign(target.callsign)
                    looking = false
                }
            }
        }
    }

    /// Their grid: online lookup first, then the FreeDV Reporter / callsign memory.
    private var grid: String {
        if let g = info?.grid, !g.isEmpty { return g }
        return gridForCallsign(target.callsign) ?? ""
    }

    private func placeLine(country: String) -> String {
        guard let loc = info?.location, !loc.isEmpty else { return country }
        return "\(loc) · \(country)"
    }

    private var distanceText: String {
        guard !grid.isEmpty, let m = distanceMeters(fromGrid: myGrid, toGrid: grid) else { return "--" }
        var text = formatDistance(meters: m, metric: unitsMetric)
        if let b = bearingDegrees(fromGrid: myGrid, toGrid: grid) {
            text += String(format: " · %.0f° ", b) + compassPoint(b)
        }
        return text
    }

    private var sourceLine: String {
        switch info?.source {
        case "HamQTH": return "Name and location: data provided by HamQTH.com. Country: cty.dat by AD1C."
        case "callook": return "Name and location: callook.info (FCC license data). Country: cty.dat by AD1C."
        // default: return "No online details yet. Country from cty.dat by AD1C. Turn on callsign lookup in Settings for names and locations."
        // CHANGED 2026-12-03 (Sal): matches the real toggle name; covers the no-HamQTH-login case
        default: return "No online details yet. Country from cty.dat by AD1C. For names and locations, turn on Look up names online in Settings > Callsign lookup. Outside the US, add a free HamQTH login."
        }
    }
}
