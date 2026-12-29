//
//  OnboardingTests.swift
//  StaccataTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Staccata

struct OnboardingTests {
    private func makeApp() async -> AppModel {
        let app = AppModel.preview()
        app.settings.hasStarted = false
        await app.loadLibrary()
        return app
    }

    // MARK: The way through

    @Test("Every step comes after the other, and Back goes the same way back")
    func goesForwardAndBack() {
        let flow = Onboarding()
        var steps = [flow.step]
        for _ in 1..<Onboarding.Step.allCases.count {
            flow.next()
            steps.append(flow.step)
        }
        #expect(steps == Onboarding.Step.allCases)
        for step in Onboarding.Step.allCases.reversed().dropFirst() {
            flow.back()
            #expect(flow.step == step)
        }
        flow.back()
        #expect(flow.step == .welcome)
    }

    @Test("Skip never misses Alerts, and then leaves out Pro", arguments: [Onboarding.Step.series, .helmet, .stripe])
    func skipGoesToAlerts(from step: Onboarding.Step) {
        let flow = Onboarding()
        while flow.step < step { flow.next() }
        #expect(flow.step.hasSkip)
        flow.skip()
        #expect(flow.step == .alerts)
        #expect(!flow.step.hasSkip)
        flow.next()
        #expect(flow.step == .ready)
        // Going back and choosing after all brings Pro back.
        flow.back()
        flow.back()
        #expect(flow.step == step)
        while flow.step < .alerts { flow.next() }
        flow.next()
        #expect(flow.step == .pro)
        flow.skip()
        #expect(flow.step == .ready)
    }

    // MARK: The choices

    @Test("The order of picking becomes the order of the series, with the others after them")
    func pickingOrder() async {
        let app = await makeApp()
        app.settings.draft.picked = [.gtwc, .f1]
        app.applyDraft()
        #expect(app.settings.followed == [.gtwc, .f1])
        #expect(app.settings.seriesOrder == [.gtwc, .f1, .wec, .imsa, .indycar, .nascar])
        #expect(app.liveWeekends.first?.id == "gtwc-2026-spa-24h")
    }

    @Test("Without choices there are defaults")
    func defaults() async {
        let app = await makeApp()
        app.applyDraft()
        #expect(app.settings.followed == Set(Series.allCases))
        #expect(app.settings.seriesOrder == Series.allCases)
        #expect(app.settings.helmet == HelmetPaint(body: .black, stripe: .red))
    }

    @Test("A helmet without a stripe is plain")
    func plainHelmet() {
        #expect(OnboardingDraft(body: .green).helmet == HelmetPaint(body: .green, stripe: .green))
        #expect(OnboardingDraft(body: .green, stripe: .white).helmet == HelmetPaint(body: .green, stripe: .white))
    }

    @Test("The choices are still there after the app was closed")
    func draftIsSaved() throws {
        let suite = "onboarding-test"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let draft = OnboardingDraft(picked: [.imsa, .f1], body: .blue, stripe: .white)
        AppSettings(defaults: defaults).draft = draft
        #expect(AppSettings(defaults: defaults).draft == draft)
        #expect(!AppSettings(defaults: defaults).hasStarted)
    }

    // MARK: The layout

    @Test("The scene and the panel fit on every iPhone", arguments: [
        CGSize(width: 375, height: 667), CGSize(width: 390, height: 844), CGSize(width: 402, height: 874), CGSize(width: 440, height: 956)
    ])
    func layoutFits(_ size: CGSize) {
        for step in Onboarding.Step.allCases {
            for content in [0, 300, 2000] as [CGFloat] {
                let layout = OnboardingLayout(size: size, safeTop: size.height < 700 ? 20 : 59, planned: step.panel, content: content)
                #expect(layout.panel <= size.height - layout.barCenter - 22)
                #expect(layout.scale > 0.2)
                #expect(layout.origin.x >= -0.01 && layout.origin.y >= -0.01)
            }
        }
        let layout = OnboardingLayout(size: OnboardingLayout.design, safeTop: 62, planned: 284, content: 0)
        #expect(layout.scale == 1 && layout.point(0, 0) == .zero && layout.panel == 284)
    }

    @Test("A trail on a track goes around the end of the lap")
    func trail() {
        let square = [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1), CGPoint(x: 0, y: 1)]
        #expect(square.point(at: 0.125) == CGPoint(x: 0.5, y: 0))
        #expect(square.point(at: 1.875) == CGPoint(x: 0, y: 0.5))
        #expect(square.trail(from: 0.5, to: 0.5, in: CGSize(width: 1, height: 1)).isEmpty)
        #expect(square.trail(from: 0, to: 1, in: CGSize(width: 10, height: 10)).count == 5)
    }
}
