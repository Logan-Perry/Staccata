//
//  ReadyStep.swift
//  Staccata
//

import SwiftUI

/// The helmet drives the track of their first race, and draws it on the way.
nonisolated enum ReadyDrive {
    /// To the start line, once around while the track appears, and then on and on.
    static let flight = 0.8, draw = 3.2, lap = 9.0

    /// How many laps it has driven.
    static func laps(at time: Double) -> Double {
        let u = (time - flight) / draw
        if u >= 1 { return 1 + (time - flight - draw) / lap }
        let x = Curve.clamp(u)
        // Ends the first lap just as fast as it drives after it.
        return x * x * (3 - 2 * x) + draw / lap * (x * x * x - x * x)
    }
}

/// From the track to the profile button.
nonisolated enum Landing {
    static let length = 1.05
    /// How long the onboarding takes to fade.
    static let fade = 0.45
    /// The picture of the round button in the size of the turning helmet, and how far its middle is off.
    private static let size = 38.4, offset = CGPoint(x: -0.62, y: 0.32)

    static func pose(at time: Double, from: HelmetPose, to button: CGRect) -> HelmetPose {
        let u = Curve.inOut(time / 0.9), rise = sin(.pi * Curve.clamp(time / 0.9))
        // Once around, and a little more or less to end at the front.
        let angle = (from.angle / 360).rounded() * 360 + 360
        let bounce = 1 + 0.16 * sin(.pi * Curve.clamp((time - 0.78) / (length - 0.78)))
        return HelmetPose(
            center: CGPoint(
                x: Curve.mix(from.center.x, button.midX + offset.x, u) - 26 * rise,
                y: Curve.mix(from.center.y, button.midY + offset.y, u)
            ),
            scale: Curve.mix(from.scale, size / HelmetPose.size, u) * bounce, angle: Curve.mix(from.angle, angle, u)
        )
    }
}

/// The track of the first race while it is being drawn.
struct ReadyScene: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let race = app.firstRace {
            TimelineView(.animation(paused: reduceMotion || flow.isLanding)) { context in
                // During the landing it only fades.
                DrawnTrack(race: race, drawn: reduceMotion || flow.isLanding ? 1 : min(1, ReadyDrive.laps(at: flow.time(at: context.date))))
            }
            .accessibilityHidden(true)
        }
    }
}

extension AppModel {
    /// The end of the onboarding. The helmet flies to the profile button, unless nothing should move.
    func start(from flow: Onboarding, reduceMotion: Bool) {
        applyDraft()
        let flies = !reduceMotion && flow.helmet.renderer != nil && shell.profileButton.width > 0
        if flies {
            shell.isHelmetFlying = true
            flow.land()
        }
        withAnimation(.easeInOut(duration: Landing.fade)) { settings.hasStarted = true }
        Task {
            if flies {
                #if DEBUG
                while Onboarding.frozenTime != nil { try? await Task.sleep(for: .seconds(60)) }
                #endif
                try? await Task.sleep(for: .seconds(max(0, flow.stepStart.addingTimeInterval(Landing.length + 0.03).timeIntervalSinceNow)))
                // The button needs a moment to draw its own. They are exactly on top of each other.
                shell.isHelmetFlying = false
                try? await Task.sleep(for: .seconds(0.12))
                flow.finishLanding()
            } else {
                try? await Task.sleep(for: .seconds(Landing.fade))
            }
            shell.titleFocuses += 1
            await syncRaceStarts()
        }
    }
}
