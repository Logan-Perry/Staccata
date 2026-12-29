//
//  OpeningMath.swift
//  Staccata
//

import CoreGraphics
import Foundation

nonisolated enum Curve {
    static func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
    static func mix(_ a: Double, _ b: Double, _ u: Double) -> Double { a + (b - a) * u }
    /// Fast, then slowly to a stop.
    static func out(_ x: Double) -> Double { 1 - pow(1 - clamp(x), 5) }
    /// Slow, fast, slow.
    static func inOut(_ x: Double) -> Double {
        let x = clamp(x)
        return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
    }
    static func soft(_ x: Double) -> Double {
        let x = clamp(x)
        return x < 0.5 ? 2 * x * x : 1 - pow(-2 * x + 2, 2) / 2
    }
}

/// The brake pad and its three slots, before it grows.
nonisolated enum Pad {
    static let scale = 0.8864
    static let size = CGSize(width: 54, height: 74), radius = 16.0
    static let slot = CGSize(width: 34, height: 9), slotStep = 16.0
    static let lean = 8.0
}

/// What the pad grows into, measured on screen.
nonisolated struct MorphTarget: Equatable {
    var pad: CGRect
    var radius: Double
    /// The three bars just before they wipe away. One without a row has no size, so its slot shrinks away.
    var bars: [CGRect]

    static let barHeight = 14.0

    init(pad: CGRect, radius: Double, bars: [CGRect]) {
        self.pad = pad
        self.radius = radius
        self.bars = bars
    }

    /// A card and its rows, from the top.
    init(card: CGRect, radius: Double, rows: [CGRect]) {
        let bars = rows.prefix(3).map { CGRect(x: $0.minX, y: $0.midY - Self.barHeight / 2, width: $0.width, height: Self.barHeight) }
        let gone = CGRect(x: card.midX, y: bars.last?.midY ?? card.midY, width: 0, height: 0)
        self.init(pad: card, radius: radius, bars: bars + Array(repeating: gone, count: 3 - bars.count))
    }
}

/// Everything there is to draw at one moment. All of it comes from one time, so nothing can run apart.
nonisolated struct OpeningFrame {
    struct Bar {
        var rect: CGRect
        /// 0 is the color of the background, 1 is Ink.
        var ink: Double
        /// How much of the row behind it is uncovered, from the left.
        var wipe: Double
    }

    /// The pad and its bars are turned around the middle of `pad`.
    var pad: CGRect
    var radius: Double
    var degrees: Double
    var opacity: Double
    /// 0 is red, 1 is the color of the card.
    var fade: Double
    var bars: [Bar]
    /// The plain background, 1 at first. The page is under it.
    var background: Double
    var isOver: Bool
}

/// The opening of every launch. `ready` is when the pad starts to grow, or `infinity` while it waits.
nonisolated enum EverydayOpening {
    static let earliest = 0.85
    static let morph = 1.36
    static let fade = 0.3

    static func frame(at t: Double, ready: Double, middle: CGPoint, target: MorphTarget) -> OpeningFrame {
        let y = (t - ready) * 1.2
        let grown = Curve.inOut(y / 0.74)
        // The lowest first, so they never cross.
        let moved = (0..<3).map { Curve.inOut((y - 0.05 - Double(2 - $0) * 0.04) / 0.7) }
        let open = (0..<3).map { Curve.out((t - 0.12 - Double($0) * 0.07) / 0.5) }
        let wipes = (0..<3).map { Curve.inOut((y - 0.76 - Double($0) * 0.07) / 0.42) }
        let k = Pad.scale * (0.9 + 0.1 * Curve.out(t / 0.6))

        let x = Curve.mix(middle.x, target.pad.midX, grown), top = Curve.mix(middle.y, target.pad.midY, grown)
        let width = Curve.mix(Pad.size.width * k, target.pad.width, grown)
        let height = Curve.mix(Pad.size.height * k, target.pad.height, grown)
        let slot = CGSize(width: Pad.slot.width * k, height: Pad.slot.height * k)
        let bars = (0..<3).map { i in
            let to = target.bars[i], u = moved[i]
            // Measured from the middle of the pad, so a slot can never leave it.
            let left = x + Curve.mix(-slot.width / 2, to.minX - target.pad.midX, u)
            let barTop = top + Curve.mix(Double(i - 1) * Pad.slotStep * k - slot.height / 2, to.minY - target.pad.midY, u)
            let barWidth = Curve.mix(slot.width * open[i], to.width, u), barHeight = Curve.mix(slot.height, to.height, u)
            return OpeningFrame.Bar(
                rect: CGRect(x: left + barWidth * wipes[i], y: barTop, width: barWidth * (1 - wipes[i]), height: barHeight),
                ink: Curve.clamp((u - 0.04) / 0.4), wipe: wipes[i]
            )
        }
        return OpeningFrame(
            pad: CGRect(x: x - width / 2, y: top - height / 2, width: width, height: height),
            radius: Curve.mix(Pad.radius * k, target.radius, grown), degrees: Pad.lean * (1 - grown),
            opacity: Curve.clamp(t / 0.24), fade: Curve.clamp((grown - 0.03) / 0.42), bars: bars,
            background: 1 - Curve.inOut((y - 0.3) / 0.6), isOver: t - ready > morph
        )
    }

    /// The pad stays small and everything fades to the page. With Reduce Motion nothing else moves either.
    static func fadeFrame(at t: Double, ready: Double, middle: CGPoint, isStill: Bool) -> OpeningFrame {
        let small = MorphTarget(pad: CGRect(origin: middle, size: .zero), radius: 0, bars: Array(repeating: .zero, count: 3))
        // Late enough for the slots to be open, and never growing.
        var frame = frame(at: isStill ? 10 : t, ready: .infinity, middle: middle, target: small)
        let left = 1 - Curve.clamp((t - ready) / fade)
        frame.opacity = Curve.clamp(t / 0.24) * left
        frame.background = left
        frame.isOver = t - ready > fade
        return frame
    }

    // Inside the card, all from 0 to 1.

    /// The real card takes over from the pad, which has the same place and color by then.
    static func showsCard(at t: Double, ready: Double) -> Bool { (t - ready) * 1.2 >= 0.64 }
    static func liveChip(at t: Double, ready: Double) -> Double { Curve.inOut(((t - ready) * 1.2 - 0.7) / 0.36) }
    /// Its opacity. It also comes up by 10 points.
    static func title(at t: Double, ready: Double) -> Double { Curve.out(((t - ready) * 1.2 - 0.72) / 0.5) }
    /// How much of the track is drawn, along its path.
    static func track(at t: Double, ready: Double) -> Double { Curve.soft(((t - ready) * 1.2 - 0.64) / 0.92) }
}
