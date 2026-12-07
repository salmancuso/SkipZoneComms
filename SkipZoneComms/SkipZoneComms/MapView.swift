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
    // ADDED 2026-11-25 (game mode)
    @State private var shots: [MapShot] = []
    @State private var now = Date()

    @AppStorage("mapBand") private var band = "All"
    @AppStorage("mapSameFrequency") private var sameFrequencyOnly = false
    @AppStorage("stationGrid") private var myGrid = ""
    @AppStorage("stationCallsign") private var myCallsign = ""
    @AppStorage("stationFrequencyMHz") private var myFrequencyMHz = "14.236"
    // ADDED 2026-11-25 (D2): Station > Display settings
    @AppStorage(kTimeShowUTC) private var timeShowUTC = false
    @AppStorage(kUnitsMetric) private var unitsMetric = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                filterBar
                Map(position: $position, selection: $selected) {
                    // CHANGED 2026-11-25 (game mode): pins now use StationPin (wobble, pop, sonar ring)
                    // MOVED 2026-12-07 (Sal): "me" is now drawn LAST (below) so it sits on top of other stations.
                    // if let me = myCoordinate {
                    //     Annotation(myCallsign.isEmpty ? "Me" : myCallsign.uppercased(), coordinate: me) {
                    //         let hit = latestHit(sid: nil, callsign: myCallsign, isMe: true)
                    //         StationPin(icon: "person.fill", color: .blue, transmitting: false,
                    //                    hitAge: hit?.age, hitSnr: hit?.snr)
                    //     }
                    // }
                    ForEach(visibleStations) { s in
                        if let c = coordinate(of: s.grid) {
                            Annotation(s.callsign, coordinate: c) {
                                let hit = latestHit(sid: s.id, callsign: s.callsign, isMe: false)
                                // StationPin(icon: s.transmitting ? "dot.radiowaves.left.and.right" : "antenna.radiowaves.left.and.right",
                                //            color: s.transmitting ? .red : .orange,
                                //            transmitting: s.transmitting,
                                //            hitAge: hit?.age, hitSnr: hit?.snr)
                                // CHANGED 2026-12-07 (Sal): small orange dot; red + bigger + ripple while transmitting
                                StationDot(transmitting: s.transmitting, hitAge: hit?.age, hitSnr: hit?.snr)
                            }
                            .tag(s.id)
                        }
                    }
                    // ADDED 2026-11-25 (game mode): shots fly sender → receiver along the great circle
                    ForEach(shots) { shot in
                        if let path = shotPath(shot) {
                            MapPolyline(coordinates: path)
                                .stroke(Color.cyan.opacity(shotLineOpacity(age: now.timeIntervalSince(shot.start))),
                                        lineWidth: 4)   // CHANGED 2026-12-07 (Sal): 3 → 4 so lines read over the dots
                                .mapOverlayLevel(level: .aboveLabels)   // ADDED 2026-12-07 (Sal): above map labels
                        }
                    }
                    // REMOVED 2026-11-25 (Sal): red me → transmitter lines read as "I'm transmitting
                    // to them". Transmitting now shows as wobble + ripple; lines only mean a real
                    // reception (cyan shots). Old code is in backup/MapView-20261125b.swift.
                    if let lastKnown = lastKnownCoordinate {
                        Annotation("\(lastHeardCall) (last known)", coordinate: lastKnown) {
                            pin(icon: "questionmark", color: .gray)
                        }
                    }
                    // MOVED here 2026-12-07 (Sal): your blue pin is drawn last so it stays on top
                    if let me = myCoordinate {
                        Annotation(myCallsign.isEmpty ? "Me" : myCallsign.uppercased(), coordinate: me) {
                            let hit = latestHit(sid: nil, callsign: myCallsign, isMe: true)
                            StationPin(icon: "person.fill", color: .blue, transmitting: false,
                                       hitAge: hit?.age, hitSnr: hit?.snr)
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
        // CHANGED 2026-11-25 (game mode): ~30 fps while shots are flying, 4 fps otherwise;
        // station data still refreshes once a second.
        .task {
            var lastData = Date.distantPast
            while !Task.isCancelled {
                now = Date()
                shots = readMapShots()
                if now.timeIntervalSince(lastData) >= 1 {
                    stations = readReporterStations()
                    reporter = readReporterShared()
                    lastHeardCall = readLiveStatus().lastCallsign
                    lastData = now
                }
                try? await Task.sleep(for: .milliseconds(shots.isEmpty ? 250 : 33))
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
            return "Reporter is off. Turn it on in Settings to see stations."
        case .connecting:
            return "Connecting to qso.freedv.org..."
        case .error:
            return "Reporter error: \(reporter.detail)"
        case .connected:
            let tx = visibleStations.filter { $0.transmitting }.count
            // return "\(visibleStations.count) stations shown, \(tx) transmitting now"
            // CHANGED 2026-12-03 (Sal): "1 station", not "1 stations"
            let n = visibleStations.count
            return "\(n) \(n == 1 ? "station" : "stations") shown, \(tx) transmitting now"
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
            // ADDED 2026-11-25: our own Reporter row is shown as the blue "me" pin instead
            if !myCallsign.isEmpty, s.callsign.uppercased() == myCallsign.uppercased() { return false }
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

    // MARK: - Game mode helpers (ADDED 2026-11-25)

    /// Where a callsign is: live Reporter station first, then the callsign → grid memory.
    private func coordinate(ofCallsign callsign: String) -> CLLocationCoordinate2D? {
        let cs = callsign.uppercased()
        if !myCallsign.isEmpty, cs == myCallsign.uppercased() { return myCoordinate }
        if let s = stations.first(where: { $0.callsign.uppercased() == cs }), let c = coordinate(of: s.grid) {
            return c
        }
        if let g = rememberedGrid(callsign: cs) { return coordinate(of: g) }
        return nil
    }

    /// The flown-so-far part of a shot's path, or nil if we don't know where both ends are.
    private func shotPath(_ shot: MapShot) -> [CLLocationCoordinate2D]? {
        guard let from = coordinate(ofCallsign: shot.fromCallsign) else { return nil }
        let to: CLLocationCoordinate2D?
        if shot.toSid == nil {
            to = myCoordinate
        } else if let s = stations.first(where: { $0.id == shot.toSid }), let c = coordinate(of: s.grid) {
            to = c
        } else {
            to = coordinate(ofCallsign: shot.toCallsign)
        }
        guard let dest = to else { return nil }
        let progress = shotFlightProgress(age: now.timeIntervalSince(shot.start))
        return greatCirclePath(from: from, to: dest, progress: progress)
    }

    /// Most recent shot that has just landed on this pin (age since landing + SNR).
    private func latestHit(sid: String?, callsign: String, isMe: Bool) -> (age: Double, snr: Int?)? {
        let cs = callsign.uppercased()
        let mine = myCallsign.uppercased()
        let hits = shots.filter { shot in
            if isMe { return shot.toSid == nil || (!mine.isEmpty && shot.toCallsign == mine) }
            return (sid != nil && shot.toSid == sid) || (!cs.isEmpty && shot.toCallsign == cs)
        }
        guard let latest = hits.max(by: { $0.start < $1.start }),
              let age = shotHitAge(age: now.timeIntervalSince(latest.start)) else { return nil }
        return (age, latest.snr)
    }

    private func distanceText(to grid: String) -> String? {
        guard let me = myCoordinate, let there = coordinate(of: grid) else { return nil }
        let meters = CLLocation(latitude: me.latitude, longitude: me.longitude)
            .distance(from: CLLocation(latitude: there.latitude, longitude: there.longitude))
        // return String(format: "%.0f mi (%.0f km)", meters / 1609.344, meters / 1000)   // before D2
        return formatDistance(meters: meters, metric: unitsMetric) + " away"   // CHANGED 2026-11-25 (D2)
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
                Text(flagPrefix(s.callsign) + s.callsign).font(.headline)   // CHANGED 2026-11-25 (D7a): flag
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
                 // CHANGED 2026-11-25 (D2): Last TX formatted per Local/UTC setting (was the raw ISO string)
                 : (s.rxOnly ? "Receive only" : (s.lastTx.isEmpty ? "Listening" : "Last TX: \(formatReporterTime(s.lastTx, utc: timeShowUTC))")))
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
