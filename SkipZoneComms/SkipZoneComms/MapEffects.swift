//
//  MapEffects.swift
//  SkipZone Comms: "game mode" for the Map tab.
//  Sender wobbles while transmitting → a shot flies along the great-circle path →
//  the receiver pops and a sonar ring spreads out, with the SNR flashing.
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Everything here is a plain function of "how old is this shot", so the map just
//  redraws ~30 times a second while shots are in flight (and slows down otherwise).
//  Structs and free functions only.
//

import SwiftUI
import CoreLocation

// MARK: - Shot timing (seconds)

nonisolated let shotFlightSeconds: Double = 0.6     // line grows from sender to receiver
nonisolated let shotHitSeconds: Double = 1.0        // pop + sonar ring + SNR flash
nonisolated let shotFadeStartSeconds: Double = 2.0  // line starts fading
// (the shot disappears at mapShotLifetime, defined in StationMap.swift)

/// 0 → 1 while the line is flying.
nonisolated func shotFlightProgress(age: Double) -> Double {
    max(0, min(1, age / shotFlightSeconds))
}

/// Line opacity: solid, then fades out before the shot expires.
nonisolated func shotLineOpacity(age: Double) -> Double {
    if age < shotFadeStartSeconds { return 1 }
    let span = max(0.01, mapShotLifetime - shotFadeStartSeconds)
    return max(0, 1 - (age - shotFadeStartSeconds) / span)
}

/// Seconds since the shot landed (nil = not landed yet, or the hit effect is over).
nonisolated func shotHitAge(age: Double) -> Double? {
    let t = age - shotFlightSeconds
    return (t >= 0 && t <= shotHitSeconds) ? t : nil
}

// MARK: - Great-circle path

/// Point a fraction f (0...1) of the way from a to b along the great circle.
nonisolated func greatCirclePoint(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D,
                                  _ f: Double) -> CLLocationCoordinate2D {
    let rad = Double.pi / 180
    let φ1 = a.latitude * rad, λ1 = a.longitude * rad
    let φ2 = b.latitude * rad, λ2 = b.longitude * rad
    let h = pow(sin((φ2 - φ1) / 2), 2) + cos(φ1) * cos(φ2) * pow(sin((λ2 - λ1) / 2), 2)
    let d = 2 * asin(min(1, sqrt(h)))
    if d < 1e-9 { return a }
    let A = sin((1 - f) * d) / sin(d)
    let B = sin(f * d) / sin(d)
    let x = A * cos(φ1) * cos(λ1) + B * cos(φ2) * cos(λ2)
    let y = A * cos(φ1) * sin(λ1) + B * cos(φ2) * sin(λ2)
    let z = A * sin(φ1) + B * sin(φ2)
    return CLLocationCoordinate2D(latitude: atan2(z, sqrt(x * x + y * y)) / rad,
                                  longitude: atan2(y, x) / rad)
}

/// The part of the path flown so far (for the growing line).
nonisolated func greatCirclePath(from a: CLLocationCoordinate2D, to b: CLLocationCoordinate2D,
                                 progress: Double, segments: Int = 40) -> [CLLocationCoordinate2D] {
    let steps = max(2, Int(Double(segments) * max(progress, 0.05)))
    return (0...steps).map { i in
        greatCirclePoint(a, b, progress * Double(i) / Double(steps))
    }
}

// MARK: - Small dot for other stations (ADDED 2026-12-07, Sal)
//
// Listening stations: a small orange dot (12 pt). Transmitting: the dot turns red, grows to 22 pt,
// and ripples. The receive-hit effects (pop, sonar ring, SNR flash) are the same as StationPin.
// Small dots keep the cyan signal lines and your blue pin from being buried in busy areas.
struct StationDot: View {
    let transmitting: Bool
    let hitAge: Double?
    let hitSnr: Int?

    var body: some View {
        ZStack {
            if transmitting {
                Circle()
                    .stroke(Color.red, lineWidth: 2)
                    .frame(width: 22, height: 22)
                    .phaseAnimator([0.0, 1.0]) { ring, phase in
                        ring.scaleEffect(1 + phase * 1.6).opacity(0.8 * (1 - phase))
                    } animation: { _ in .easeOut(duration: 1.0) }
            }

            if let t = hitAge {
                let r = t / shotHitSeconds
                Circle()
                    .stroke(Color.cyan, lineWidth: 3)
                    .frame(width: 16, height: 16)
                    .scaleEffect(1 + r * 3)
                    .opacity(1 - r)
            }

            Circle()
                .fill(transmitting ? Color.red : Color.orange)
                .frame(width: transmitting ? 22 : 12, height: transmitting ? 22 : 12)
                .overlay(Circle().stroke(.white, lineWidth: transmitting ? 2 : 1))
                .shadow(color: .black.opacity(0.3), radius: 1)
                .scaleEffect(popScale)
                .animation(.spring(duration: 0.35), value: transmitting)

            if let t = hitAge, let snr = hitSnr {
                Text("\(snr >= 0 ? "+" : "")\(snr) dB")
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)
                    .background(Capsule().fill(Color.cyan))
                    .offset(y: -20 - 10 * (t / shotHitSeconds))
                    .opacity(1 - t / shotHitSeconds)
            }
        }
        .frame(width: 32, height: 32)        // comfortable tap target even though the dot is small
        .contentShape(Rectangle())
    }

    /// Same "got hit" bounce as StationPin: up to 1.6x and back within 0.3 s.
    private var popScale: Double {
        guard let t = hitAge, t < 0.3 else { return 1 }
        return 1 + 0.6 * sin(Double.pi * t / 0.3)
    }
}

// MARK: - Pin with effects

struct StationPin: View {
    let icon: String
    let color: Color
    let transmitting: Bool      // wobble + outgoing ripple
    let hitAge: Double?         // seconds since a shot landed here (pop + sonar ring)
    let hitSnr: Int?            // flashes above the pin during the hit

    var body: some View {
        ZStack {
            if transmitting {
                // Outgoing ripple while transmitting (loops on its own).
                Circle()
                    .stroke(color, lineWidth: 2)
                    .frame(width: 28, height: 28)
                    .phaseAnimator([0.0, 1.0]) { ring, phase in
                        ring.scaleEffect(1 + phase * 1.6).opacity(0.8 * (1 - phase))
                    } animation: { _ in .easeOut(duration: 1.0) }
            }

            if let t = hitAge {
                // Sonar ring spreading out from the receiver.
                let r = t / shotHitSeconds
                Circle()
                    .stroke(Color.cyan, lineWidth: 3)
                    .frame(width: 28, height: 28)
                    .scaleEffect(1 + r * 3)
                    .opacity(1 - r)
            }

            pinBody
                .scaleEffect(popScale)

            if let t = hitAge, let snr = hitSnr {
                Text("\(snr >= 0 ? "+" : "")\(snr) dB")
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
                    .padding(.horizontal, 4)
                    .background(Capsule().fill(Color.cyan))
                    .offset(y: -26 - 10 * (t / shotHitSeconds))
                    .opacity(1 - t / shotHitSeconds)
            }
        }
    }

    private var pinBody: some View {
        Group {
            if transmitting {
                basePin
                    .phaseAnimator([-10.0, 10.0]) { pin, angle in
                        pin.rotationEffect(.degrees(angle))      // the "shake"
                    } animation: { _ in .easeInOut(duration: 0.09) }
            } else {
                basePin
            }
        }
    }

    private var basePin: some View {
        Image(systemName: icon)
            .font(.caption.bold())
            .foregroundStyle(.white)
            .padding(6)
            .background(Circle().fill(color))
            .overlay(Circle().stroke(.white, lineWidth: 1.5))
    }

    /// Quick "got hit" bounce: up to 1.6x and back within 0.3 s.
    private var popScale: Double {
        guard let t = hitAge, t < 0.3 else { return 1 }
        return 1 + 0.6 * sin(Double.pi * t / 0.3)
    }
}
