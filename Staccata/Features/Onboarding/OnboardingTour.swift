//
//  OnboardingTour.swift
//  Staccata
//

#if DEBUG
import Foundation

/// Goes through the whole onboarding by itself, to measure how smooth it is on a real iPhone: `-onboardingTour YES`.
/// Its choices go to settings of their own, so the ones of the person stay.
enum OnboardingTour {
    static let isOn = UserDefaults.standard.bool(forKey: "onboardingTour")

    static func makeApp() -> AppModel {
        let suite = "onboarding-tour"
        guard isOn, let defaults = UserDefaults(suiteName: suite) else { return AppModel() }
        defaults.removePersistentDomain(forName: suite)
        return AppModel(defaults: defaults, activitySender: QuietActivitySender(), iconChanger: QuietIconChanger())
    }

    static func play(_ flow: Onboarding, in app: AppModel) async {
        guard isOn else { return }
        func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
        await wait(6)
        app.nextStep(of: flow)
        for series in [Series.f1, .gtwc, .imsa] {
            await wait(0.6)
            app.settings.draft.picked.append(series)
        }
        await wait(0.8)
        app.nextStep(of: flow)
        await wait(1)
        app.paint(.body, .blue, motion: flow.helmet, isStill: false)
        await wait(1.6)
        // Turned by hand, for four seconds.
        for step in 0..<240 {
            flow.helmet.drag(by: CGFloat(step) * 2)
            await wait(1.0 / 60)
        }
        flow.helmet.letGo(speed: 600, isStill: false)
        await wait(1.5)
        app.nextStep(of: flow)
        await wait(1)
        app.paint(.stripe, .gold, motion: flow.helmet, isStill: false)
        await wait(1.6)
        app.nextStep(of: flow)
        await wait(4)
        app.nextStep(of: flow)
        await wait(6)
        flow.answerAlerts(false, in: app)
        await wait(10)
        app.skipStep(of: flow)
        await wait(7)
        app.start(from: flow, reduceMotion: false)
    }
}
#endif
