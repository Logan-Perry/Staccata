//
//  TrackHaptics.swift
//  Staccata
//

import CoreHaptics
import UIKit

/// The taps that go with a track moving between its card and its page. Meant to be barely there.
enum TrackTap {
    case lift, settle, drop

    func play() {
        switch self {
        case .lift: UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.35)
        case .settle: UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.35)
        case .drop: UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: 0.5)
        }
    }
}

/// What the light lap feels like: a faint tick in every corner, a little stronger the tighter it is,
/// and a soft tap at the finish line.
///
/// Starting the haptic engine takes a moment, so all of it happens away from the main thread.
actor LapHaptics {
    static let shared = LapHaptics()

    private var engine: CHHapticEngine?
    private var player: (any CHHapticPatternPlayer)?

    /// Gets everything ready, so the lap can start without a wait. Does nothing on devices without haptics.
    func prepare(path: [CGPoint], duration: TimeInterval, pace: LapPace) async {
        player = nil
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let engine = try self.engine ?? CHHapticEngine()
            self.engine = engine
            // Leaves music and podcasts alone.
            engine.playsHapticsOnly = true
            engine.isAutoShutdownEnabled = true
            try await engine.start()
            player = try engine.makePlayer(with: Self.pattern(path: path, duration: duration, pace: pace))
        } catch {
            engine = nil
        }
    }

    func start() {
        try? player?.start(atTime: CHHapticTimeImmediate)
    }

    func stop() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
    }

    private static func pattern(path: [CGPoint], duration: TimeInterval, pace: LapPace) throws -> CHHapticPattern {
        var events = LapCorner.all(on: path).map { corner in
            tick(at: pace.time(at: corner.progress) * duration, intensity: 0.16 + 0.16 * corner.tightness, sharpness: 0.4)
        }
        events.append(tick(at: duration, intensity: 0.45, sharpness: 0.25))
        return try CHHapticPattern(events: events, parameters: [])
    }

    private static func tick(at time: TimeInterval, intensity: Double, sharpness: Double) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(intensity)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(sharpness)),
            ],
            relativeTime: time
        )
    }
}

/// How the light speeds up and slows down over the lap, shared by the picture and the haptics.
nonisolated struct LapPace: Sendable {
    /// Pulls away, then brakes a little at the end.
    static let lap = LapPace(start: CGPoint(x: 0.3, y: 0.1), end: CGPoint(x: 0.6, y: 0.95))

    let start: CGPoint
    let end: CGPoint

    var timingFunction: CAMediaTimingFunction {
        CAMediaTimingFunction(controlPoints: Float(start.x), Float(start.y), Float(end.x), Float(end.y))
    }

    /// When the light gets to a point on the track. Both go from 0 to 1.
    func time(at progress: Double) -> Double {
        var low = 0.0, high = 1.0
        for _ in 0..<24 {
            let middle = (low + high) / 2
            if Self.curve(middle, start.y, end.y) < progress { low = middle } else { high = middle }
        }
        return Self.curve(low, start.x, end.x)
    }

    private static func curve(_ t: Double, _ a: Double, _ b: Double) -> Double {
        3 * (1 - t) * (1 - t) * t * a + 3 * (1 - t) * t * t * b + t * t * t
    }
}

/// A corner found in the drawing of a track.
nonisolated struct LapCorner {
    /// Where on the lap it is, from 0 to 1.
    let progress: Double
    /// From 0 for a bend to 1 for a hairpin.
    let tightness: Double

    /// The path has equal steps, so a corner is a place where the direction changes most.
    static func all(on path: [CGPoint]) -> [LapCorner] {
        let count = path.count
        let reach = max(1, count / 60)
        guard count > reach * 4 else { return [] }

        let turns = (0..<count).map { index -> Double in
            let before = path[(index - reach + count) % count], here = path[index], after = path[(index + reach) % count]
            // Paths are fractions of a 4:3 picture.
            let from = atan2((here.y - before.y) * 3, (here.x - before.x) * 4)
            let to = atan2((after.y - here.y) * 3, (after.x - here.x) * 4)
            return abs(remainder(to - from, 2 * Double.pi))
        }

        // Ticks closer together than this blur into one, and the ends belong to the start and the finish.
        let gap = max(reach, count / 22)
        var corners: [Int] = []
        for index in turns.indices.sorted(by: { turns[$0] > turns[$1] }) {
            guard turns[index] > 0.35 else { break }
            guard index > gap / 2, index < count - gap,
                  corners.allSatisfy({ abs($0 - index) >= gap }) else { continue }
            corners.append(index)
        }
        return corners.sorted().map {
            LapCorner(progress: Double($0) / Double(count), tightness: min(1, turns[$0] / 1.6))
        }
    }
}
