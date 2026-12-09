//
//  Waterfall.swift
//  SkipZone Comms: Live RX waterfall (feature B), 0 to 3 kHz, like FreeDV's.
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  How it works (Python analogy: numpy.fft on a sliding buffer):
//   - processLiveChunk hands every block of 8 kHz radio audio to waterfallPush().
//   - Every 512 samples (64 ms) we window the block, run an FFT (Apple's Accelerate,
//     no extra license) and keep the 0-3 kHz bins (192 bins of 15.6 Hz) as one row in dB.
//   - The screen asks for the rows 4 times a second and turns them into a small image.
//  Structs and free functions only; Apple's DFT object is just held, never subclassed.
//

import Foundation
import Accelerate
import CoreGraphics
import Synchronization
import SwiftUI

// MARK: - Settings

nonisolated let waterfallFFTSize = 512          // 64 ms at 8 kHz
nonisolated let waterfallBins = 192             // 0..3000 Hz at 8000/512 = 15.625 Hz per bin
nonisolated let waterfallMaxRows = 160          // about 10 s of history
nonisolated let waterfallMaxHz: Double = 3000

// MARK: - Shared state (rxQueue writes, screen reads)

nonisolated struct WaterfallState {
    var pending: [Float] = []                   // audio waiting for the next 512-sample frame
    var rows: [[Float]] = []                    // rows[0] = newest, each row = waterfallBins dB values
    var rowCount: Int = 0                       // ADDED 2026-11-25 (D1): bumps on every new row so the screen knows when to redraw
}

nonisolated let waterfallState = Mutex(WaterfallState())

// Apple's FFT object and the Hann window, built once. Only used on rxQueue.
nonisolated(unsafe) let waterfallDFT = try? vDSP.DiscreteFourierTransform(
    count: waterfallFFTSize, direction: .forward, transformType: .complexComplex, ofType: Float.self)
nonisolated let waterfallWindow: [Float] = vDSP.window(
    ofType: Float.self, usingSequence: .hanningDenormalized, count: waterfallFFTSize, isHalfWindow: false)

// MARK: - Audio side (called on rxQueue)

/// Add 8 kHz radio audio; makes a new waterfall row for every 512 samples.
nonisolated func waterfallPush(_ samples: UnsafePointer<Float>, count n: Int) {
    guard let dft = waterfallDFT, n > 0 else { return }
    waterfallState.withLock { st in
        st.pending.append(contentsOf: UnsafeBufferPointer(start: samples, count: n))
        while st.pending.count >= waterfallFFTSize {
            let frame = Array(st.pending.prefix(waterfallFFTSize))
            st.pending.removeFirst(waterfallFFTSize)

            let windowed = vDSP.multiply(frame, waterfallWindow)
            let zeros = [Float](repeating: 0, count: waterfallFFTSize)
            // FIX 2026-11-25: this SDK's transform writes into output arrays (inout), not a returned tuple.
            var outReal = [Float](repeating: 0, count: waterfallFFTSize)
            var outImag = [Float](repeating: 0, count: waterfallFFTSize)
            dft.transform(inputReal: windowed, inputImaginary: zeros,
                          outputReal: &outReal, outputImaginary: &outImag)

            var row = [Float](repeating: 0, count: waterfallBins)
            for b in 0..<waterfallBins {
                let re = outReal[b]
                let im = outImag[b]
                row[b] = 10 * log10f(re * re + im * im + 1e-12)    // power in dB
            }
            st.rows.insert(row, at: 0)
            if st.rows.count > waterfallMaxRows { st.rows.removeLast() }
            st.rowCount += 1                    // ADDED 2026-11-25 (D1)
        }
    }
}

nonisolated func readWaterfallRows() -> [[Float]] {
    waterfallState.withLock { st in st.rows }
}

nonisolated func resetWaterfall() {
    waterfallState.withLock { $0 = WaterfallState() }
}

// ADDED 2026-11-25 (D1): how many rows have been made so far (cheap check, no copy of the rows).
nonisolated func readWaterfallRowCount() -> Int {
    waterfallState.withLock { st in st.rowCount }
}

// MARK: - Picture side (called by the screen)

/// FreeDV-style colors: black → blue → green → red as the signal gets stronger.
nonisolated func waterfallColor(_ t: Float) -> (UInt8, UInt8, UInt8) {
    switch t {
    case ..<0.33:
        let k = t / 0.33
        return (0, 0, UInt8(255 * k))
    case ..<0.66:
        let k = (t - 0.33) / 0.33
        return (0, UInt8(255 * k), UInt8(255 * (1 - k)))
    default:
        let k = min(1, (t - 0.66) / 0.34)
        return (UInt8(255 * k), UInt8(255 * (1 - k)), 0)
    }
}

/// Turns the rows into an image (newest at the top). Auto-scales to the average level,
/// so a quiet radio like the QMX still shows a readable picture.
nonisolated func makeWaterfallImage(_ rows: [[Float]]) -> CGImage? {
    guard !rows.isEmpty else { return nil }
    let w = waterfallBins
    let h = waterfallMaxRows

    var sum: Float = 0
    var count = 0
    for r in rows { for v in r { sum += v; count += 1 } }
    let lo = sum / Float(max(count, 1)) - 3       // a bit below average = black
    let hi = lo + 30                              // 30 dB of color range

    var px = [UInt8](repeating: 0, count: w * h * 4)
    for (y, r) in rows.enumerated() where y < h {
        for x in 0..<w {
            let raw = (r[x] - lo) / (hi - lo)
            let t: Float = raw.isFinite ? max(0, min(1, raw)) : 0   // guard against NaN/inf
            let (red, green, blue) = waterfallColor(t)
            let i = (y * w + x) * 4
            px[i] = red
            px[i + 1] = green
            px[i + 2] = blue
            px[i + 3] = 255
        }
    }
    guard let provider = CGDataProvider(data: Data(px) as CFData) else { return nil }
    return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4,
                   space: CGColorSpaceCreateDeviceRGB(),
                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                   provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
}

// MARK: - The view

struct WaterfallView: View {
    let image: CGImage?
    private let labels = ["0", "0.5k", "1.0k", "1.5k", "2.0k", "2.5k", "3.0k"]
    // ADDED 2026-12-09 (Sal): taller on iPad (regular width) so signals don't look squashed
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        VStack(spacing: 2) {
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    // Rectangle().fill(Color.black)
                    // CHANGED 2026-12-07 (Sal, dark mode #1): black only when there's a picture; a soft panel
                    // plus a hint while idle, so the waterfall doesn't vanish into a black background.
                    Rectangle().fill(image == nil ? Color(.secondarySystemBackground) : Color.black)
                    if let image {
                        Image(decorative: image, scale: 1)
                            .resizable()
                            .interpolation(.low)
                    } else {
                        Text("Tap Start receiving to see the band")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    // RADE centers on 1.5 kHz
                    // CHANGED 2026-12-09 (Sal): only once there's a picture, so the idle hint text isn't crossed out
                    if image != nil {
                        Rectangle()
                            .fill(Color.red.opacity(0.8))
                            .frame(width: 1)
                            .offset(x: geo.size.width * (1500 / waterfallMaxHz))
                    }
                }
            }
            // .frame(height: 150)
            .frame(height: sizeClass == .regular ? 220 : 150)   // CHANGED 2026-12-09 (Sal): 220 pt on iPad
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8)             // ADDED 2026-12-07 (Sal, dark mode #1): visible edge
                .stroke(Color.secondary.opacity(0.35), lineWidth: 1))

            HStack(spacing: 0) {
                ForEach(Array(labels.enumerated()), id: \.offset) { i, label in
                    Text(label)
                    if i < labels.count - 1 { Spacer(minLength: 0) }
                }
            }
            .font(.caption2.monospacedDigit())
            .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Smooth live waterfall (ADDED 2026-11-25, D1)
//
// The Live RX screen used to rebuild the waterfall in its 4x-a-second refresh, so ~4 rows
// appeared at once, then a pause. This view checks ~20x a second on its own and redraws
// only when a new row exists (a new row arrives every 64 ms). The image is 192 x 160 pixels,
// so the extra work is tiny. Python analogy: a small polling loop that re-renders on change.
// Old version (kept for reference): a .task polling loop. After switching tabs and back the
// loop sometimes didn't restart, so the picture froze while the receiver kept running (Sal, 2026-12-07).
// struct LiveWaterfallView: View {
//     @State private var image: CGImage? = nil
//     @State private var lastCount = -1
//
//     var body: some View {
//         WaterfallView(image: image)
//             .task {
//                 while !Task.isCancelled {
//                     let count = readWaterfallRowCount()
//                     if count != lastCount {
//                         lastCount = count
//                         image = makeWaterfallImage(readWaterfallRows())
//                     }
//                     try? await Task.sleep(for: .milliseconds(50))
//                 }
//             }
//     }
// }

// CHANGED 2026-12-07 (Sal): a TimelineView ticks ~20x a second whenever the waterfall is on
// screen, with nothing to restart after a tab switch. The image is only rebuilt when a new row exists.
struct LiveWaterfallView: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.05)) { _ in
            WaterfallView(image: currentWaterfallImage())
        }
    }
}

/// ADDED 2026-12-07: cached picture, rebuilt only when the row count changes (Python analogy: memoize on rowCount).
@MainActor private var waterfallImageCache: (count: Int, image: CGImage?) = (-1, nil)

@MainActor func currentWaterfallImage() -> CGImage? {
    let count = readWaterfallRowCount()
    if count != waterfallImageCache.count {
        waterfallImageCache = (count, makeWaterfallImage(readWaterfallRows()))
    }
    return waterfallImageCache.image
}
