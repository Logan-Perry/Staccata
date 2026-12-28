//
//  OpeningMath.swift
//
//  Not compiled. The timing and the shapes of both loading animations, for a screen of 402 x 874.
//  Everything comes from one time value, so nothing can run apart.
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

/// The pad, its three slots, and what the pad grows into.
nonisolated enum Pad {
    /// At full size: 47.9 x 65.6, corner radius 14.2. The slots are 30.1 x 8 and 14.2 apart.
    static let scale = 0.8864
    static let size = CGSize(width: 54, height: 74), radius = 16.0
    static let slot = CGSize(width: 34, height: 9), slotStep = 16.0
    static let lean = 8.0
    static let middle = CGPoint(x: 201, y: 437)
}

/// Where the morph goes. Measure these on screen, the numbers below are only from the pictures.
nonisolated struct MorphTarget {
    var pad: CGRect
    var radius: Double
    /// The bars just before they wipe away.
    var bars: [CGRect]

    /// The panel of Welcome. It goes 60 below the screen, so its lower corners are never seen.
    static let welcome = MorphTarget(
        pad: CGRect(x: 0, y: 590, width: 402, height: 344), radius: 38,
        bars: [CGRect(x: 20, y: 624, width: 325, height: 26),   // the title, as wide as its text
               CGRect(x: 20, y: 669, width: 340, height: 12),   // the line under it, as wide as its text
               CGRect(x: 16, y: 736, width: 370, height: 56)]   // the button. It stays, and does not wipe away
    )
    /// The first card on Today and its three rows.
    static let today = MorphTarget(
        pad: CGRect(x: 16, y: 118, width: 342, height: 588), radius: 34,
        bars: [580.5, 624.5, 668.5].map { CGRect(x: 36, y: $0, width: 302, height: 14) }
    )
}

/// Everything there is to draw at one moment.
nonisolated struct OpeningFrame {
    struct Bar {
        var rect: CGRect
        /// 0 is the color of the background, 1 is Ink. The line under the title of Welcome ends in InkSecondary.
        var ink: Double
        /// How much of the real thing behind it is uncovered, from the left.
        var wipe: Double
    }

    /// Turn the pad and its bars around the middle of `pad`.
    var pad: CGRect, radius: Double, degrees: Double, opacity: Double
    /// 0 is #D62C20, 1 is the color of the panel or the card.
    var fade: Double
    var bars: [Bar]
    /// The plain background, 1 at first. The page is under it.
    var background: Double
    /// Only in the first opening: the middle of the pad while it uncovers the name, and how far the name has moved.
    var nameEdge: Double?, nameShift: Double
    var isOver: Bool
}

private nonisolated func makeFrame(
    middle: CGPoint, grown u: Double, bars o: [Double], open g: [Double], wipes: [Double], size z: Double, lean: Double,
    opacity: Double, background: Double, target: MorphTarget, nameEdge: Double? = nil, nameShift: Double = 0, isOver: Bool
) -> OpeningFrame {
    let k = Pad.scale * z
    let x = Curve.mix(middle.x, target.pad.midX, u), y = Curve.mix(middle.y, target.pad.midY, u)
    let w = Curve.mix(Pad.size.width * k, target.pad.width, u), h = Curve.mix(Pad.size.height * k, target.pad.height, u)
    let bars = o.indices.map { i -> OpeningFrame.Bar in
        let to = target.bars[i], slotW = Pad.slot.width * k, slotH = Pad.slot.height * k
        // Measured from the middle of the pad, so a slot can never leave it.
        let left = x + Curve.mix(-slotW / 2, to.minX - target.pad.midX, o[i])
        let top = y + Curve.mix(Double(i - 1) * Pad.slotStep * k - slotH / 2, to.minY - target.pad.midY, o[i])
        let width = Curve.mix(slotW * g[i], to.width, o[i]), height = Curve.mix(slotH, to.height, o[i])
        return .init(rect: CGRect(x: left + width * wipes[i], y: top, width: width * (1 - wipes[i]), height: height),
                     ink: Curve.clamp((o[i] - 0.04) / 0.4), wipe: wipes[i])
    }
    return OpeningFrame(
        pad: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), radius: Curve.mix(Pad.radius * k, target.radius, u),
        degrees: lean * (1 - u), opacity: opacity, fade: Curve.clamp((u - 0.03) / 0.42), bars: bars, background: background,
        nameEdge: nameEdge, nameShift: nameShift, isOver: isOver
    )
}

/// Step 3. `ready` is when the morph starts: 0.85, or later when the data is not there yet.
nonisolated enum EverydayOpening {
    static func frame(at t: Double, ready: Double = 0.85, target: MorphTarget) -> OpeningFrame {
        let y = (t - ready) * 1.2
        return makeFrame(
            middle: Pad.middle, grown: Curve.inOut(y / 0.74),
            // The lowest first, so they never cross.
            bars: (0..<3).map { Curve.inOut((y - 0.05 - Double(2 - $0) * 0.04) / 0.7) },
            open: (0..<3).map { Curve.out((t - 0.12 - Double($0) * 0.07) / 0.5) },
            wipes: (0..<3).map { Curve.inOut((y - 0.76 - Double($0) * 0.07) / 0.42) },
            size: 0.9 + 0.1 * Curve.out(t / 0.6), lean: Pad.lean, opacity: Curve.clamp(t / 0.24),
            background: 1 - Curve.inOut((y - 0.3) / 0.6), target: target, isOver: t - ready > 1.36
        )
    }

    /// Inside the card, all from 0 to 1.
    static func liveChip(at t: Double, ready: Double = 0.85) -> Double { Curve.inOut(((t - ready) * 1.2 - 0.7) / 0.36) }
    /// Its opacity. It also comes up by 10 points.
    static func title(at t: Double, ready: Double = 0.85) -> Double { Curve.out(((t - ready) * 1.2 - 0.72) / 0.5) }
    /// How much of the track is drawn, as a mask along its path.
    static func track(at t: Double, ready: Double = 0.85) -> Double { Curve.soft(((t - ready) * 1.2 - 0.64) / 0.92) }
}

/// Step 8. `ready` is when it drives back: 2.1, or later when the data is not there yet.
nonisolated enum FirstOpening {
    /// The middle of the pad on the left, and on the right of the name.
    static let left = 95.5, right = 303.5
    /// The name: 190 wide, its left edge at 74.6, its picture 39.1 high with the top at 413.1.
    static let name = CGRect(x: 74.6, y: 413.1, width: 190, height: 39.1)
    /// The name is uncovered up to a line that leans 8 degrees like the pad, this far left of the middle of the pad.
    static let edge = -31.9

    static func frame(at t: Double, ready: Double = 2.1, target: MorphTarget = .welcome) -> OpeningFrame {
        let x = t - ready
        let go = Curve.clamp((t - 0.6) / 0.98), drive = 1 - pow(1 - pow(go, 1.7), 3.4), back = Curve.inOut(x / 0.52)
        let place = Curve.mix(Curve.mix(left, right, drive), Pad.middle.x, back)
        // Back when it pulls away, forward when it brakes.
        let lean = Pad.lean - 6 * sin(.pi * Curve.clamp(go / 0.34)) + 3.5 * sin(.pi * Curve.clamp((go - 0.3) / 0.6))
        return makeFrame(
            middle: CGPoint(x: place, y: Pad.middle.y), grown: Curve.inOut((x - 0.34) / 0.72),
            bars: (0..<3).map { Curve.inOut((x - 0.4 - Double($0) * 0.045) / 0.7) },
            open: (0..<3).map { Curve.out((t - 0.26 - Double($0) * 0.085) / 0.62) },
            // The third is the button, which stays.
            wipes: [Curve.inOut((x - 1.04) / 0.42), Curve.inOut((x - 1.11) / 0.42), 0],
            size: 0.9 + 0.1 * Curve.out((t - 0.1) / 0.7), lean: lean, opacity: Curve.clamp((t - 0.1) / 0.28),
            background: 1 - Curve.inOut((x - 0.42) / 0.6), target: target,
            nameEdge: go > 0 && back < 1 ? place + edge : nil, nameShift: 152 * back, isOver: x > 1.62
        )
    }

    /// The words on the button, and the line under it.
    static func buttonText(at t: Double, ready: Double = 2.1) -> Double { Curve.clamp((t - ready - 1.05) / 0.25) }
    static func note(at t: Double, ready: Double = 2.1) -> Double { Curve.clamp((t - ready - 1.2) / 0.3) }
    /// When the first track begins to draw.
    static let trackStarts = 3.14
}
