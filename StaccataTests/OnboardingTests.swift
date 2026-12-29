//
//  OnboardingTests.swift
//  StaccataTests
//

import CoreGraphics
import Foundation
import Metal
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
                // Between the buttons at the top and the panel.
                #expect(layout.origin.x >= -0.01 && layout.point(0, 106).y >= layout.barCenter + 23.9)
                #expect(layout.point(0, 874 - step.panel).y <= size.height - layout.panel + 0.1)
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

    // MARK: The helmet

    @Test("Every side of the helmet has a picture, and the nearest one is taken")
    func sides() {
        for index in 0..<HelmetPictures.count {
            #expect(Bundle.main.url(forResource: String(format: "helmet-turn-%02d", index), withExtension: "webp") != nil)
        }
        #expect(HelmetPictures.index(of: 0) == 0)
        #expect(HelmetPictures.index(of: 3.7) == 0 && HelmetPictures.index(of: 3.8) == 1)
        #expect(HelmetPictures.index(of: -7.5) == 47 && HelmetPictures.index(of: 360) == 0 && HelmetPictures.index(of: -725) == 47)
        // Straight at us, away from us, to the right and to the left.
        #expect([90, 270, 0, 180].map { HelmetPictures.index(of: HelmetPose.angle(driving: $0)) } == [44, 20, 32, 8])
    }

    @Test("The pictures and the shader work, and only a few pictures stay in memory")
    func picturesLoad() async throws {
        let device = try #require(MTLCreateSystemDefaultDevice()), pictures = try #require(HelmetPictures(device: device))
        #expect(pictures.outline != nil)
        #expect(await HelmetRenderer.make() != nil)
        for angle in stride(from: 0.0, through: 720, by: 30) {
            _ = pictures.texture(at: angle)
            try await Task.sleep(for: .milliseconds(30))
        }
        for _ in 0..<100 where pictures.texture(at: 720)?.index != 0 || pictures.count > 15 { try await Task.sleep(for: .milliseconds(30)) }
        #expect(pictures.texture(at: 720)?.index == 0)
        #expect(pictures.count <= 15)
    }

    @Test("Turning by hand follows the finger, and near the front it stops exactly there")
    func turning() async throws {
        let motion = HelmetMotion()
        motion.drag(by: 100)
        #expect(abs(motion.angle(at: .now) + 83) < 0.01)
        motion.letGo(speed: 0, isStill: false)
        #expect(abs(motion.angle(at: .now.addingTimeInterval(5)) + 83) < 0.01)
        motion.drag(by: -92)
        motion.letGo(speed: 0, isStill: false)
        #expect(abs(motion.angle(at: .now.addingTimeInterval(9))) < 0.01)
    }

    @Test("A new color washes over the old one and the helmet turns around once")
    func washing() {
        let motion = HelmetMotion(), red = HelmetPaint(body: .red, stripe: .red).tones
        motion.paint(over: [.primer, .primer], isStill: false)
        let half = motion.look(red, at: .now.addingTimeInterval(HelmetMotion.washTime / 2))
        #expect(half.paint == [.primer, .primer] && half.newPaint == red && !half.isFade)
        #expect(motion.look(red, at: .now.addingTimeInterval(1)) == HelmetLook(paint: red))
        #expect(motion.angle(at: .now.addingTimeInterval(2)) == -360)
        let still = HelmetMotion()
        still.paint(over: [.primer, .primer], isStill: true)
        #expect(still.angle(at: .now.addingTimeInterval(2)) == 0)
        #expect(still.look(red, at: .now.addingTimeInterval(0.1)).isFade)
    }

    @Test("Surprise Me always changes something", .timeLimit(.minutes(1)))
    func surprise() async {
        let app = await makeApp(), motion = HelmetMotion()
        for _ in 0..<30 {
            let old = app.settings.draft
            app.surprise(.body, motion: motion, isStill: true)
            #expect(app.settings.draft.body != nil && app.settings.draft.body != old.body)
            app.surprise(.stripe, motion: motion, isStill: true)
            #expect(app.settings.draft.stripe != nil && app.settings.draft.stripe != old.stripe)
            #expect(app.settings.draft.stripe != app.settings.draft.body)
        }
    }

    @Test("VoiceOver says what the helmet looks like")
    func spokenHelmet() {
        #expect(HelmetPaint(body: .red, stripe: .white).spoken == "Your helmet, red with a white stripe")
        #expect(HelmetPaint(body: .red, stripe: .red).spoken == "Your helmet, red all over")
    }

    // MARK: Alerts and Pro

    @Test("The answer about alerts is kept, and only counts on that step", arguments: [true, false])
    func alerts(isOn: Bool) async {
        let app = await makeApp(), flow = Onboarding()
        app.settings.raceStartAlerts = !isOn
        flow.answerAlerts(isOn, in: app)
        #expect(app.settings.raceStartAlerts != isOn && flow.step == .welcome)
        while flow.step < .alerts { flow.next() }
        flow.answerAlerts(isOn, in: app)
        #expect(app.settings.raceStartAlerts == isOn && flow.step == .pro)
        // A second answer cannot skip a step.
        flow.answerAlerts(isOn, in: app)
        #expect(flow.step == .pro)
    }

    @Test("Going on without Pro ends on the free plan, also after starting the trial")
    func continueFree() async {
        let app = await makeApp(), flow = Onboarding()
        while flow.step < .pro { flow.next() }
        app.plan.isPro = true
        app.nextStep(of: flow)
        flow.back()
        app.skipStep(of: flow)
        #expect(flow.step == .ready && !app.plan.isPro)
    }

    @Test("The helmet goes from third to first between second 2 and second 8")
    func proRace() {
        #expect(ProRace(at: 0).words == "You're 3rd" && ProRace(at: 2).place == 3)
        #expect(ProRace(at: 8).words == "You're leading" && ProRace(at: 60).place == 1)
        let places = stride(from: 0.0, through: 10, by: 0.05).map { ProRace(at: $0).place }
        #expect(places == places.sorted(by: >) && Set(places) == [1, 2, 3])
        // Everyone has a place of their own.
        for time in stride(from: 0.0, through: 20, by: 0.3) {
            let race = ProRace(at: time)
            #expect(Set(race.theirs.indices.map(race.place(of:)) + [race.place]) == [1, 2, 3, 4])
        }
    }

    // MARK: Ready

    @Test("The sentence names the first card on Today", arguments: [
        ([Series.f1, .gtwc], "Austria is live right now."), ([.gtwc, .f1], "Spa is live right now."),
        ([.imsa], "Your first race is The Glen at 12:10 PM."), ([.indycar], "Your first race is Mid-Ohio, next Sunday."),
        ([.wec], "Your first race is São Paulo, on July 12.")
    ])
    func sentence(picked: [Series], text: String) async {
        let app = await makeApp()
        app.settings.draft.picked = picked
        app.applyDraft()
        #expect(app.firstRaceSentence == text)
        #expect(app.todayCards.first == app.firstRace)
        app.plan.isPro = true
        #expect(app.trialSentence == "Pro is on, free until July 5.")
        app.plan.isPro = false
        #expect(app.trialSentence == nil)
    }

    @Test("Every series alone has a first race that is also the first card")
    func firstRaces() async {
        let app = await makeApp()
        for series in Series.allCases {
            app.settings.draft.picked = [series]
            app.applyDraft()
            #expect(app.firstRace != nil && app.todayCards.first == app.firstRace)
        }
    }

    @Test("The helmet draws the track once and never stops or jumps")
    func readyDrive() {
        #expect(ReadyDrive.laps(at: 0) == 0 && ReadyDrive.laps(at: 0.8) == 0)
        #expect(abs(ReadyDrive.laps(at: 4) - 1) < 1e-9 && abs(ReadyDrive.laps(at: 13) - 2) < 1e-9)
        let laps = stride(from: 0.8, through: 20, by: 1.0 / 60).map(ReadyDrive.laps)
        let steps = zip(laps.dropFirst(), laps).map { $0 - $1 }
        #expect(steps.allSatisfy { $0 >= 0 && $0 < 0.01 })
        #expect(zip(steps.dropFirst(), steps).allSatisfy { abs($0 - $1) < 0.0004 })
    }

    @Test("The flight begins where the helmet is and ends on the button")
    func landing() {
        let from = HelmetPose(center: CGPoint(x: 90, y: 300), scale: 0.25, angle: 500)
        let button = CGRect(x: 342, y: 62, width: 44, height: 44)
        #expect(Landing.pose(at: 0, from: from, to: button) == from)
        let end = Landing.pose(at: Landing.length, from: from, to: button)
        #expect(abs(end.center.x - 363.38) < 0.01 && abs(end.center.y - 84.32) < 0.01)
        #expect(abs(end.scale * HelmetPose.size - 38.4) < 0.01)
        #expect(end.angle.truncatingRemainder(dividingBy: 360) == 0)
        #expect(Landing.pose(at: 5, from: from, to: button).center == end.center)
    }
}
