//
//  HelmetMotion.swift
//  Staccata
//

import CoreGraphics
import Foundation
import Observation

/// Where the helmet is on the screen, how large, and which way it faces.
nonisolated struct HelmetPose: Equatable {
    var center: CGPoint
    /// 1 is 324 points wide, as when it gets painted.
    var scale: Double
    /// In degrees. 0 is the view of our normal pictures.
    var angle: Double
    var opacity = 1.0

    static let size = 324.0

    func mixed(with other: HelmetPose, _ u: Double) -> HelmetPose {
        // The short way around.
        let turn = (other.angle - angle).remainder(dividingBy: 360)
        return HelmetPose(
            center: CGPoint(x: Curve.mix(center.x, other.center.x, u), y: Curve.mix(center.y, other.center.y, u)),
            scale: Curve.mix(scale, other.scale, u), angle: angle + turn * u, opacity: Curve.mix(opacity, other.opacity, u)
        )
    }

    /// Facing the way it drives on the screen, where 0 is to the right and 90 is down.
    static func angle(driving heading: Double) -> Double { 240 + heading }
}

/// How the helmet looks at one moment.
nonisolated struct HelmetLook: Equatable {
    var paint = [HelmetTone.primer, .primer]
    var newPaint: [HelmetTone]?
    /// How far the new color has washed over the old one.
    var wash = 0.0
    /// With Reduce Motion the new color fades in everywhere at once.
    var isFade = false
    var light = 1.0
    /// The middle of the beam in the dark, in picture points.
    var beam: Double?
    /// How dark the shadow under it is.
    var shadow = 0.34
}

/// The colors in linear light, for the turning helmet.
nonisolated enum HelmetTone: Equatable {
    case primer, color(HelmetColor)

    var linear: SIMD3<Float> {
        switch self {
        case .primer: [0.300, 0.300, 0.315]
        case .color(.black): [0.012, 0.012, 0.014]
        case .color(.red): [0.800, 0.018, 0.006]
        case .color(.gold): [0.930, 0.235, 0.004]
        case .color(.green): [0.004, 0.210, 0.145]
        case .color(.blue): [0.012, 0.115, 0.620]
        case .color(.purple): [0.170, 0.055, 0.660]
        case .color(.white): [0.800, 0.790, 0.770]
        }
    }
}

nonisolated extension HelmetPaint {
    /// `nil` for primer, which only the turning helmet can show.
    init?(_ tones: [HelmetTone]) {
        guard tones.count == 2, case .color(let body) = tones[0], case .color(let stripe) = tones[1] else { return nil }
        self.init(body: body, stripe: stripe)
    }

    var tones: [HelmetTone] { [.color(body), .color(stripe)] }

    /// "Your helmet, red with a white stripe"
    var spoken: String {
        body == stripe ? "Your helmet, \(body.rawValue) all over" : "Your helmet, \(body.rawValue) with a \(stripe.rawValue) stripe"
    }
}

nonisolated extension OnboardingDraft {
    var tones: [HelmetTone] {
        guard let body else { return [.primer, .primer] }
        return [.color(body), .color(stripe ?? body)]
    }
}

/// The parts of the helmet's movement that depend on what the person does: turning it by hand and painting it.
/// Read once per frame, so only what the views show is observed.
@Observable
final class HelmetMotion {
    /// Our normal pictures, which are sharper. Shown over the turning helmet while it stands still at the front.
    struct Sharp: Equatable {
        let pose: HelmetPose
        let paint: HelmetPaint
    }

    private(set) var sharp: Sharp?
    private(set) var renderer: HelmetRenderer?
    /// Whether this device cannot show the turning helmet.
    private(set) var hasFailed = false

    func prepare() async {
        guard renderer == nil, !hasFailed else { return }
        renderer = await HelmetRenderer.make()
        hasFailed = renderer == nil
    }

    /// Called for every frame, with how many frames it has looked the same.
    func settle(_ shot: (pose: HelmetPose, look: HelmetLook)?, stillness: Int) {
        #if DEBUG
        // To compare the turning helmet with our normal pictures.
        if UserDefaults.standard.bool(forKey: "onlyTurningHelmet") { return }
        #endif
        var new: Sharp?
        if let (pose, look) = shot, stillness > 4, look.newPaint == nil, look.light == 1, look.beam == nil,
           abs(pose.angle.remainder(dividingBy: 360)) < 0.5, let paint = HelmetPaint(look.paint) {
            new = Sharp(pose: pose, paint: paint)
        }
        if new != sharp { sharp = new }
    }

    private enum Turn {
        case still(Double)
        /// Rolls on after the finger has let go, and stops by itself.
        case rolling(from: Double, speed: Double, start: Date)
        /// Once around.
        case spin(from: Double, to: Double, start: Date)
    }

    static let washTime = 0.62
    private static let spinTime = 1.0
    private static let rollTime = 0.32
    private static let degreesPerPoint = 0.83

    @ObservationIgnored private var turn = Turn.still(0)
    @ObservationIgnored private var grabbed: Double?
    @ObservationIgnored private var washing: (old: [HelmetTone], start: Date, isFade: Bool)?
    /// The last pose drawn. The next step begins there.
    @ObservationIgnored var shown: HelmetPose?
    @ObservationIgnored private(set) var from: HelmetPose?

    func angle(at date: Date) -> Double {
        switch turn {
        case .still(let angle): return angle
        case .rolling(let from, let speed, let start):
            return from + speed * Self.rollTime * (1 - exp(-date.timeIntervalSince(start) / Self.rollTime))
        case .spin(let from, let to, let start):
            return Curve.mix(from, to, Curve.inOut(date.timeIntervalSince(start) / Self.spinTime))
        }
    }

    func look(_ paint: [HelmetTone], at date: Date) -> HelmetLook {
        var look = HelmetLook(paint: paint)
        if let washing {
            let u = date.timeIntervalSince(washing.start) / Self.washTime
            if u < 1 { look = HelmetLook(paint: washing.old, newPaint: paint, wash: max(0, u), isFade: washing.isFade) }
        }
        return look
    }

    // MARK: The person

    func drag(by distance: CGFloat) {
        let start = grabbed ?? angle(at: .now)
        grabbed = start
        // The side under the finger goes along with it.
        turn = .still(start - distance * Self.degreesPerPoint)
    }

    func letGo(speed: CGFloat, isStill: Bool) {
        guard grabbed != nil else { return }
        let angle = angle(at: .now), degrees = isStill ? 0 : min(max(-speed * Self.degreesPerPoint, -900), 900)
        grabbed = nil
        // Close to the front it comes to rest exactly there, where our sharper pictures take over.
        let end = angle + degrees * Self.rollTime, front = (end / 360).rounded() * 360
        turn = .rolling(from: angle, speed: abs(end - front) < 14 ? (front - angle) / Self.rollTime : degrees, start: .now)
    }

    /// A new color washes over it, and it turns around once.
    func paint(over old: [HelmetTone], isStill: Bool) {
        washing = (old, .now, isStill)
        guard !isStill else { return }
        let angle = angle(at: .now)
        turn = .spin(from: angle, to: (angle / 360).rounded() * 360 - 360, start: .now)
    }

    /// The next step starts from where the helmet is now.
    func leave(_ step: Onboarding.Step, time: Double) {
        from = shown
        turn = .still(0)
        grabbed = nil
        washing = nil
    }
}
