//
//  HelmetStage.swift
//  Staccata
//

import Foundation

/// Where the helmet is and how it looks at any moment. One helmet goes through all of the steps.
struct HelmetStage {
    let step: Onboarding.Step
    let layout: OnboardingLayout
    /// What it is painted with now.
    let paint: [HelmetTone]
    /// The track of the race in Pro.
    var proTrack: StageTrack?
    /// The track of their first race in Ready.
    var readyTrack: StageTrack?
    /// The profile button, while the helmet flies to it.
    var button: CGRect?
    let reduceMotion: Bool
    let motion: HelmetMotion
    /// The seconds since the step began.
    let time: (Date) -> Double

    /// How long it takes to its place in a new step.
    private static let travel = 0.65

    func shot(at date: Date) -> (pose: HelmetPose, look: HelmetLook)? {
        let time = time(date)
        var look = motion.look(paint, at: date)
        if let button, let from = motion.from {
            look.shadow *= 1 - Curve.clamp(time / 0.5)
            return (Landing.pose(at: time, from: from, to: button), look)
        }
        light(&look, at: time)
        guard let pose = pose(at: time, date) else {
            motion.shown = nil
            return nil
        }
        motion.shown = pose
        return (pose, look)
    }

    private func pose(at time: Double, _ date: Date) -> HelmetPose? {
        guard var goal = goal(at: time, date) else {
            // Back at Series it fades away where it was.
            guard var last = motion.from, time < 0.25 else { return nil }
            last.opacity = 1 - time / 0.25
            return last
        }
        guard let from = motion.from else {
            // It comes down from a little above.
            let come = Curve.out(time / 0.7)
            if !reduceMotion { goal.center.y -= 40 * (1 - come) }
            goal.opacity = Curve.clamp(time / 0.3)
            return goal
        }
        if reduceMotion {
            // It is gone for a moment instead of moving, unless it stays.
            guard abs(from.center.y - goal.center.y) > 1 || abs(from.scale - goal.scale) > 0.01 else { return goal }
            var pose = time < 0.15 ? from : goal
            pose.opacity = Curve.clamp(abs(time - 0.15) / 0.15)
            return pose
        }
        let travel = step == .ready ? ReadyDrive.flight : Self.travel
        return time < travel ? from.mixed(with: goal, Curve.inOut(time / travel)) : goal
    }

    /// Where it wants to be in this step.
    private func goal(at time: Double, _ date: Date) -> HelmetPose? {
        func pose(_ x: CGFloat, _ y: CGFloat, _ scale: Double, angle: Double) -> HelmetPose {
            HelmetPose(center: layout.point(x, y), scale: scale * layout.scale, angle: angle)
        }
        switch step {
        case .welcome, .series: return nil
        case .helmet, .stripe: return pose(201, 342, 1, angle: motion.angle(at: date))
        case .reveal: return pose(201, 345, 1.127, angle: reduceMotion ? 0 : -360 * Curve.inOut((time - Reveal.lights.lowerBound) / 1.15))
        case .alerts:
            guard !reduceMotion else { return pose(200, 434, 0.737, angle: 0) }
            let jump = 26 * sin(.pi * Curve.clamp((time - RaceStart.go) / 0.5))
            return pose(200, 434 - jump, 0.737, angle: -360 * Curve.inOut((time - RaceStart.go) / 1.0))
        case .ready:
            // A race without a picture of its track.
            guard let track = readyTrack, track.path.count > 1 else { return pose(200, 366, 0.6, angle: 0) }
            return driving(on: track, at: reduceMotion ? 0 : ReadyDrive.laps(at: time))
        case .pro:
            guard let track = proTrack else { return pose(200, 434, 0.737, angle: 0) }
            return driving(on: track, at: ProRace(at: reduceMotion ? 20 : time).mine)
        }
    }

    /// A quarter of its size, and looking where it goes.
    private func driving(on track: StageTrack, at part: Double) -> HelmetPose {
        let place = track.place(at: part)
        return HelmetPose(
            center: layout.point(place.x, place.y - 6), scale: 0.25 * layout.scale, angle: HelmetPose.angle(driving: track.heading(at: part))
        )
    }

    private func light(_ look: inout HelmetLook, at time: Double) {
        let shadow = look.shadow
        switch step {
        case .reveal:
            look.shadow = shadow * (1 - Curve.clamp(time / 0.4))
            guard !reduceMotion else { return }
            let on = Curve.clamp((time - Reveal.lights.lowerBound) / (Reveal.lights.upperBound - Reveal.lights.lowerBound))
            look.light = Curve.mix(Curve.mix(1, 0.1, Curve.clamp(time / 0.35)), 1, on)
            if Reveal.beam.contains(time) {
                let way = (time - Reveal.beam.lowerBound) / (Reveal.beam.upperBound - Reveal.beam.lowerBound)
                look.beam = Curve.mix(-90, 600, way)
            }
        case .alerts: look.shadow = shadow * Curve.clamp(time / 0.6)
        default: break
        }
    }
}

/// The times of the moment when the lights go out and on again.
nonisolated enum Reveal {
    static let dark = 0.6
    static let beam = 0.3...1.5
    static let lights = 1.35...1.7
    static let title = 1.5, words = 1.6
}
