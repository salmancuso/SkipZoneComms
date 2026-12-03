//
//  Reporter.swift
//  SkipZone Comms: FreeDV Reporter client (feature C1), so W6SAL shows up on
//  https://qso.freedv.org like FreeDV does. Receive reports now; transmit status ready for Phase 2.
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Protocol learned by READING freedv-backend src/reporting/FreeDVReporter.cpp (BSD, Mooneer Salem).
//  No code copied; the Socket.IO framing below is our own (freedv-backend's SocketIoClient.cpp is GPL,
//  so it was not used). Transport: Apple's URLSessionWebSocketTask (no third-party library, no classes).
//
//  Socket.IO over Engine.IO v4, in plain terms (Python analogy: a websocket loop with string prefixes):
//    server "0{...}"        → open; we reply "40{auth json}"
//    server "40{...}"       → namespace connected
//    server "42[name,data]" → event (we wait for "connection_successful", then send our status)
//    server "44{...}"       → connection refused
//    server "2"             → ping; we reply "3" (pong)
//

import Foundation
import Synchronization

// MARK: - Shared state

nonisolated struct ReporterConfig: Sendable {
    var callsign = ""
    var grid = ""
    var frequencyHz: UInt64 = 0
    var message = ""
    // var version = "SkipZone Comms 0.1"
    var version = "SkipZone Comms"   // CHANGED 2026-12-03 (Sal): no version number in the Version column
    var os = "iOS"
    // var rxOnly = true           // flips to false when Phase 2 (transmit) exists
    var rxOnly = false             // CHANGED 2026-11-29: transmit works, so report as a TX-capable station
                                   // (with rx_only true the site shows "Receive Only" and no "Transmitting")
    var mode = "RADEV1"
    var transmitting = false
}

nonisolated enum ReporterState: String, Sendable {
    case off = "Off"
    case connecting = "Connecting..."
    case connected = "Connected"
    case error = "Error"
}

nonisolated struct ReporterShared: Sendable {
    var config = ReporterConfig()
    var state: ReporterState = .off
    var detail = ""
    var ready = false              // true after "connection_successful"
}

nonisolated let reporterShared = Mutex(ReporterShared())
nonisolated func readReporterShared() -> ReporterShared { reporterShared.withLock { s in s } }

// One run = one long-lived task (reconnects inside) + an outbox of frames to send.
nonisolated struct ReporterRun: Sendable {
    let task: Task<Void, Never>
    let outbox: AsyncStream<String>.Continuation
}

nonisolated let reporterRun = Mutex<ReporterRun?>(nil)
nonisolated let reporterSocket = Mutex<URLSessionWebSocketTask?>(nil)

// Encrypted connection first (Apple's App Transport Security prefers it). FreeDV itself uses
// ws:// on port 80; if wss:// fails we'll see it in the Station tab status. (Hypothesis to test.)
nonisolated let reporterURL = URL(string: "wss://qso.freedv.org/socket.io/?EIO=4&transport=websocket")!
nonisolated let reporterReconnectSeconds: UInt64 = 10

// MARK: - Start / stop

nonisolated func reporterStart(_ config: ReporterConfig) {
    reporterStop()
    reporterShared.withLock {
        $0.config = config
        $0.state = .connecting
        $0.detail = ""
        $0.ready = false
    }
    let (stream, outbox) = AsyncStream<String>.makeStream()
    let task = Task.detached { await reporterLoop(outbox: stream) }
    reporterRun.withLock { $0 = ReporterRun(task: task, outbox: outbox) }
}

nonisolated func reporterStop() {
    let run = reporterRun.withLock { r -> ReporterRun? in
        let old = r
        r = nil
        return old
    }
    run?.outbox.finish()
    run?.task.cancel()
    reporterSocket.withLock {
        $0?.cancel(with: .goingAway, reason: nil)
        $0 = nil
    }
    reporterShared.withLock {
        $0.state = .off
        $0.detail = ""
        $0.ready = false
    }
    clearReporterStations()   // ADDED 2026-11-25 (C3)
}

// MARK: - Things the app reports (safe to call anytime; dropped if not connected)

nonisolated func reporterSetFrequency(hz: UInt64) {
    reporterShared.withLock { $0.config.frequencyHz = hz }
    reporterQueue(reporterEvent("freq_change", ["freq": hz]))
}

nonisolated func reporterSetMessage(_ message: String) {
    reporterShared.withLock { $0.config.message = message }
    reporterQueue(reporterEvent("message_update", ["message": message]))
}

/// Phase 2 (transmit) will call this on PTT press/release so the map shows "Transmitting".
nonisolated func reporterSetTransmitting(_ transmitting: Bool) {
    let mode = reporterShared.withLock { s -> String in
        s.config.transmitting = transmitting
        return s.config.mode
    }
    reporterQueue(reporterEvent("tx_report", ["mode": mode, "transmitting": transmitting]))
}

/// Receive report. callsign "" = "hearing a RADE signal, callsign unknown" (FreeDV sends these
/// every 10 s while in sync; real callsigns come with feature C2).
nonisolated func reporterSendReceive(callsign: String, snr: Int) {
    reporterQueue(reporterEvent("rx_report", ["callsign": callsign, "mode": "RADEV1", "snr": snr]))
}

// MARK: - Internals

nonisolated func reporterQueue(_ frame: String) {
    reporterRun.withLock { $0?.outbox.yield(frame) }
}

nonisolated func reporterJSON(_ object: Any) -> String {
    guard let data = try? JSONSerialization.data(withJSONObject: object),
          let text = String(data: data, encoding: .utf8) else { return "{}" }
    return text
}

nonisolated func reporterEvent(_ name: String, _ payload: [String: Any]) -> String {
    "42" + reporterJSON([name, payload])
}

nonisolated func reporterAuth(_ c: ReporterConfig) -> [String: Any] {
    [
        "role": "report",
        "callsign": c.callsign,
        "grid_square": c.grid,
        "version": c.version,
        "rx_only": c.rxOnly,
        "os": c.os,
        "protocol_version": 2,
    ]
}

nonisolated func reporterLoop(outbox: AsyncStream<String>) async {
    await withTaskGroup(of: Void.self) { group in
        // Sender: one consumer for the whole run; sends only when the server is ready.
        group.addTask {
            for await frame in outbox {
                let ws = reporterSocket.withLock { $0 }
                let ready = reporterShared.withLock { $0.ready }
                if let ws, ready {
                    try? await ws.send(.string(frame))
                }
            }
        }
        // Connection, with automatic reconnect.
        group.addTask {
            while !Task.isCancelled {
                await reporterConnectOnce()
                if Task.isCancelled { break }
                reporterShared.withLock {
                    $0.ready = false
                    if $0.state != .error { $0.state = .connecting }
                }
                try? await Task.sleep(nanoseconds: reporterReconnectSeconds * 1_000_000_000)
            }
        }
        await group.waitForAll()
    }
}

nonisolated func reporterConnectOnce() async {
    let ws = URLSession.shared.webSocketTask(with: reporterURL)
    reporterSocket.withLock { $0 = ws }
    ws.resume()
    defer {
        ws.cancel(with: .goingAway, reason: nil)
        reporterSocket.withLock { if $0 === ws { $0 = nil } }
    }
    do {
        while !Task.isCancelled {
            let message = try await ws.receive()
            if case .string(let text) = message {
                try await reporterHandle(text, ws: ws)
            }
        }
    } catch {
        if !Task.isCancelled {
            reporterShared.withLock {
                $0.state = .error
                $0.detail = error.localizedDescription
                $0.ready = false
            }
        }
    }
}

nonisolated func reporterHandle(_ text: String, ws: URLSessionWebSocketTask) async throws {
    if text.hasPrefix("0") {
        // Engine.IO open → Socket.IO connect with our station details.
        clearReporterStations()   // ADDED 2026-11-25 (C3): server replays everything via bulk_update
        let cfg = reporterShared.withLock { $0.config }
        try await ws.send(.string("40" + reporterJSON(reporterAuth(cfg))))
    } else if text == "2" {
        try await ws.send(.string("3"))
    } else if text.hasPrefix("44") {
        reporterShared.withLock {
            $0.state = .error
            $0.detail = "Server refused: " + String(text.dropFirst(2))
            $0.ready = false
        }
    } else if text.hasPrefix("42") {
        let body = text.dropFirst(2)
        if body.hasPrefix("[\"connection_successful\"") {
            let cfg = reporterShared.withLock { s -> ReporterConfig in
                s.ready = true
                s.state = .connected
                s.detail = ""
                return s.config
            }
            // Same order FreeDV uses once fully connected: frequency, TX state, message.
            try await ws.send(.string(reporterEvent("freq_change", ["freq": cfg.frequencyHz])))
            try await ws.send(.string(reporterEvent("tx_report", ["mode": cfg.mode, "transmitting": cfg.transmitting])))
            try await ws.send(.string(reporterEvent("message_update", ["message": cfg.message])))
        }
        // ADDED 2026-11-25 (feature C3): every event also updates the station table for the map.
        applyReporterEventJSON(body)
    }
}
