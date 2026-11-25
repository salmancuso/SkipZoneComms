//
//  MapView.swift
//  SkipZone Comms: Map tab (feature C3). FreeDV Reporter stations on Apple Maps:
//  red = transmitting now, orange = on the air, blue = you, gray = "last known"
//  (a callsign we decoded off the air, placed from the callsign → grid memory).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//

import SwiftUI
import MapKit
import CoreLocation

struct MapView: View {
    @State private var stations: [ReporterStation] = []
    @State private var reporter = ReporterShared()
    @State private var lastHeardCall = ""
    @State private var selected: String? = nil
    @State private var position: MapCameraPosition = .automatic

    @AppStorage("mapBand") private var band = "All"
    @AppStorage("mapSameFrequency") private var sameFrequencyOnly = false
    @AppStorage("stationGrid") private var myGrid = ""
    @AppStorage("stationCallsign") private var myCallsign = ""
    @AppStorage("stationFrequencyMHz") private var myFrequencyMHz = "14.236"

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                filterBar
                Map(position: $position, selection: $selected) {
                    if let me = myCoordinate {
                        Annotation(myCallsign.isEmpty ? "Me" : myCallsign.uppercased(), coordinate: me) {
                            pin(icon: "person.fill", color: .blue)
                        }
                    }
                    ForEach(visibleStations) { s in
                        if let c = coordinate(of: s.grid) {
                            Annotation(s.callsign, coordinate: c) {
                                pin(icon: s.transmitting ? "dot.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right",
                                    color: s.transmitting ? .red : .orange)
                            }
                            .tag(s.id)
                        }
                    }
                    if let me = myCoordinate {
                        ForEach(visibleStations.filter { $0.transmitting }) { s in
                            if let c = coordinate(of: s.grid) {
                                MapPolyline(coordinates: [me, c])
                                    .stroke(.red, lineWidth: 2)
                            }
                        }
                    }
                    if let lastKnown = lastKnownCoordinate {
                        Annotation("\(lastHeardCall) (last known)", coordinate: lastKnown) {
                            pin(icon: "questionmark", color: .gray)
                        }
                    }
                }
                .mapStyle(.standard(elevation: .flat))
                .overlay(alignment: .bottom) {
                    if let s = selectedStation {
                        stationCard(s)
                            .padding()
                    }
                }
            }
            .navigationTitle("Map")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task {
            while !Task.isCancelled {
                stations = readReporterStations()
                reporter = readReporterShared()
                lastHeardCall = readLiveStatus().lastCallsign
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    // MARK: - Filter bar

    private var filterBar: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Picker("Band", selection: $band) {
                    Text("All bands").tag("All")
                    ForEach(hamBands, id: \.name) { b in
                        Text(b.name).tag(b.name)
                    }
                }
                .pickerStyle(.menu)
                Toggle("Same freq as me", isOn: $sameFrequencyOnly)
                    .font(.footnote)
            }
            Text(statusLine)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
    }

    private var statusLine: String {
        switch reporter.state {
        case .off:
            return "Reporter is off. Turn it on in the Station tab to see stations."
        case .connecting:
            return "Connecting to qso.freedv.org..."
        case .error:
            return "Reporter error: \(reporter.detail)"
        case .connected:
            let tx = visibleStations.filter { $0.transmitting }.count
            return "\(visibleStations.count) stations shown, \(tx) transmitting now"
        }
    }

    // MARK: - Data helpers

    private var myFrequencyHz: UInt64? {
        guard let mhz = Double(myFrequencyMHz), mhz > 0 else { return nil }
        return UInt64((mhz * 1_000_000).rounded())
    }

    private var visibleStations: [ReporterStation] {
        stations.filter { s in
            guard !s.callsign.isEmpty, coordinate(of: s.grid) != nil else { return false }
            if band != "All", bandName(for: s.freqHz) != band { return false }
            if sameFrequencyOnly, let mine = myFrequencyHz {
                let diff = s.freqHz > mine ? s.freqHz - mine : mine - s.freqHz
                if diff > 3_000 { return false }          // within 3 kHz = same channel
            }
            return true
        }
        .sorted { $0.callsign < $1.callsign }
    }

    private var selectedStation: ReporterStation? {
        guard let id = selected else { return nil }
        return stations.first { $0.id == id }
    }

    private func coordinate(of grid: String) -> CLLocationCoordinate2D? {
        guard let c = gridCenter(grid) else { return nil }
        return CLLocationCoordinate2D(latitude: c.latitude, longitude: c.longitude)
    }

    private var myCoordinate: CLLocationCoordinate2D? { coordinate(of: myGrid) }

    /// A callsign we decoded off the air that isn't on the live list: place it from memory.
    private var lastKnownCoordinate: CLLocationCoordinate2D? {
        guard !lastHeardCall.isEmpty,
              !stations.contains(where: { $0.callsign.uppercased() == lastHeardCall.uppercased() }),
              let g = rememberedGrid(callsign: lastHeardCall) else { return nil }
        return coordinate(of: g)
    }

    private func distanceText(to grid: String) -> String? {
        guard let me = myCoordinate, let there = coordinate(of: grid) else { return nil }
        let meters = CLLocation(latitude: me.latitude, longitude: me.longitude)
            .distance(from: CLLocation(latitude: there.latitude, longitude: there.longitude))
        return String(format: "%.0f mi (%.0f km)", meters / 1609.344, meters / 1000)
    }

    // MARK: - Pieces

    private func pin(icon: String, color: Color) -> some View {
        Image(systemName: icon)
            .font(.caption.bold())
            .foregroundStyle(.white)
            .padding(6)
            .background(Circle().fill(color))
            .overlay(Circle().stroke(.white, lineWidth: 1.5))
    }

    private func stationCard(_ s: ReporterStation) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(s.callsign).font(.headline)
                Text(s.grid).foregroundStyle(.secondary)
                Spacer()
                Button {
                    selected = nil
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                }
            }
            if s.freqHz > 0 {
                Text(String(format: "%.4f MHz", Double(s.freqHz) / 1_000_000)
                     + (bandName(for: s.freqHz).map { "  (\($0))" } ?? ""))
            }
            Text(s.transmitting ? "Transmitting now (\(s.mode))"
                 : (s.rxOnly ? "Receive only" : (s.lastTx.isEmpty ? "Listening" : "Last TX: \(s.lastTx)")))
                .foregroundStyle(s.transmitting ? .red : .primary)
            if !s.heardCallsign.isEmpty {
                Text("Heard \(s.heardCallsign)" + (s.heardSnr.map { " at \($0) dB" } ?? ""))
            }
            if !s.message.isEmpty {
                Text(s.message).font(.footnote).foregroundStyle(.secondary)
            }
            HStack {
                if !s.version.isEmpty {
                    Text(s.version).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if let d = distanceText(to: s.grid) {
                    Text(d).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    MapView()
}
