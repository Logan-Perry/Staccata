//
//  LitTrack.swift
//  Staccata
//

import UIKit

/// A circuit picture without its glow, and the brush that covers the track in it.
///
/// The pictures have a solid track and a see-through glow, so the two can be told apart.
nonisolated struct LitTrack: Sendable {
    let image: CGImage
    /// How far the middle of the track sits under the path, which runs along its top. A share of the width.
    let offset: Double
    /// How wide the track is. A share of the width.
    let width: Double

    /// Reads every pixel, so it stays off the main thread.
    @concurrent
    static func load(_ name: String, path: [CGPoint]) async -> LitTrack? {
        guard let source = UIImage(named: name)?.cgImage,
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: nil, width: source.width, height: source.height, bitsPerComponent: 8, bytesPerRow: source.width * 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { return nil }
        let columns = source.width, rows = source.height
        context.draw(source, in: CGRect(x: 0, y: 0, width: columns, height: rows))
        guard let data = context.data else { return nil }
        let pixels = data.bindMemory(to: UInt32.self, capacity: columns * rows)

        // Where two parts of a track are close together, the glow between them is nearly solid too.
        let glow: UInt32 = 252
        var samples: [CGPoint] = []
        for row in 0..<rows {
            for column in 0..<columns {
                let index = row * columns + column
                let alpha = pixels[index].littleEndian >> 24
                if alpha < glow {
                    pixels[index] = 0
                } else if row % 10 == 0, column % 10 == 0 {
                    // Both in shares of the width, so distances are the same in every direction.
                    samples.append(CGPoint(x: Double(column) / Double(columns), y: Double(row) / Double(columns)))
                }
            }
        }
        guard let image = context.makeImage(), !samples.isEmpty, !path.isEmpty else { return nil }

        let line = path.map { CGPoint(x: $0.x, y: $0.y * Double(rows) / Double(columns)) }
        // The drawings differ in thickness, so try a few places and keep the one that needs the thinnest brush.
        let fits = stride(from: 0.008, through: 0.02, by: 0.003).map { offset in
            let distances = samples.map { sample in
                line.reduce(Double.infinity) { nearest, point in
                    let x = point.x - sample.x, y = point.y + offset - sample.y
                    return min(nearest, x * x + y * y)
                }
            }.sorted()
            return (offset: offset, reach: distances[(distances.count - 1) * 995 / 1000].squareRoot())
        }
        guard let best = fits.min(by: { $0.reach < $1.reach }) else { return nil }
        return LitTrack(image: image, offset: best.offset, width: best.reach * 2 + 0.003)
    }
}
