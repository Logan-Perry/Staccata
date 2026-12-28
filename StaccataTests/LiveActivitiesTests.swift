//
//  LiveActivitiesTests.swift
//  StaccataTests
//

import ActivityKit
import Foundation
import Testing
@testable import Staccata

/// Counts what would be on the Lock Screen, and is as slow as the real one.
private final class TestSender: ActivitySender {
    var isAllowed = true
    var showing = 0
    var most = 0
    var starts = 0
    var states: [[ActivityRace]] = []
    var staleDates: [Date] = []
    var palettes: [SeriesPalette] = []
    var alerts = 0
    var onDismiss: () -> Void = {}
    let (allowedUpdates, allowed) = AsyncStream.makeStream(of: Bool.self)

    var isShowing: Bool { showing > 0 }

    func start(_ state: RaceActivityAttributes.ContentState, staleDate: Date) throws {
        showing += 1
        starts += 1
        most = max(most, showing)
        states.append(state.races)
        palettes.append(state.palette)
        staleDates.append(staleDate)
    }

    func update(_ state: RaceActivityAttributes.ContentState, staleDate: Date, alert: AlertConfiguration?) async {
        await Task.yield()
        states.append(state.races)
        palettes.append(state.palette)
        staleDates.append(staleDate)
        if alert != nil { alerts += 1 }
    }

    func end() async {
        try? await Task.sleep(for: .milliseconds(3))
        showing = 0
    }
}

/// A loop that stands where the test puts it.
private final class TestClock: DateProviding, @unchecked Sendable {
    nonisolated(unsafe) var seconds = 0.0
    nonisolated let loop: SampleLoop

    init(_ loop: SampleLoop) { self.loop = loop }

    nonisolated var now: Date { moment(at: .now).now }
    nonisolated func moment(at date: Date) -> SampleLoop.Moment { loop.moment(at: loop.start.addingTimeInterval(seconds)) }
    nonisolated func nextChange(after date: Date) -> Date? { date.addingTimeInterval(1000) }
}

@MainActor
struct LiveActivitiesTests {
    private let defaults: UserDefaults
    private let clock: TestClock
    private let sender = TestSender()

    init() throws {
        let name = "test.activities.\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: name))
        let file: LiveFile = try BundledJSON.load("live")
        clock = TestClock(SampleLoop(start: Date(timeIntervalSinceReferenceDate: 0), race: file.races.first { $0.mode == .laps }))
    }

    private func makeApp(hides: Bool = false) async -> AppModel {
        var dependencies = AppDependencies.live
        dependencies.dateProvider = clock
        let app = AppModel(dependencies: dependencies, defaults: defaults, activitySender: sender)
        if app.privacy.isHiding != hides { app.privacy.isHiding = hides }
        // Live timing is part of it.
        app.plan.isPro = true
        await app.load()
        await app.activities.settle()
        return app
    }

    /// Lets the loop that watches the app do its work.
    private func wait(until condition: () -> Bool) async {
        for _ in 0..<1000 where !condition() { try? await Task.sleep(for: .milliseconds(5)) }
    }

    private func go(_ app: AppModel, to seconds: Double) async {
        clock.seconds = seconds
        app.live.refresh()
        let races = app.activityRaces
        await wait { sender.states.last == races }
    }

    @Test func offUntilTurnedOn() async {
        // What an older version saved does not count.
        defaults.set(true, forKey: "settings.liveActivities")
        let app = await makeApp()
        await go(app, to: 100)
        #expect(!app.activities.isOn)
        #expect(sender.starts == 0)
    }

    @Test func onAndOff() async {
        let app = await makeApp()
        app.activities.turnOn()
        await app.activities.settle()
        #expect(sender.showing == 1)
        #expect(sender.states.last?.map(\.name) == ["Austria", "Spa"])
        #expect((sender.staleDates.last?.timeIntervalSinceNow ?? 0) > 1050)
        app.activities.turnOff()
        await app.activities.settle()
        #expect(sender.showing == 0)
        await go(app, to: 100)
        #expect(sender.showing == 0)
        #expect(sender.starts == 1)
    }

    @Test func quickTapsNeverLeaveTwo() async {
        let app = await makeApp()
        for _ in 0..<10 {
            app.activities.turnOn()
            await Task.yield()
            app.activities.turnOff()
        }
        await app.activities.settle()
        #expect(sender.showing == 0)
        for _ in 0..<10 {
            app.activities.turnOff()
            app.activities.turnOn()
            try? await Task.sleep(for: .milliseconds(1))
        }
        await app.activities.settle()
        #expect(sender.showing == 1)
        #expect(sender.most == 1)
    }

    @Test func swipingItAwayTurnsTheSwitchOff() async {
        let app = await makeApp()
        app.activities.turnOn()
        await app.activities.settle()
        sender.showing = 0
        sender.onDismiss()
        await go(app, to: 60)
        #expect(!app.activities.isOn)
        #expect(sender.starts == 1)
    }

    @Test func notAllowed() async {
        let app = await makeApp()
        sender.isAllowed = false
        app.activities.turnOn()
        #expect(!app.activities.isOn)
        #expect(app.activities.isRefused)
        sender.isAllowed = true
        app.activities.turnOn()
        await app.activities.settle()
        sender.allowed.yield(false)
        await wait { !app.activities.isOn }
        #expect(!app.activities.isOn)
    }

    @Test func carriesOnAfterALaunch() async {
        let first = await makeApp()
        first.activities.turnOn()
        await first.activities.settle()
        let second = await makeApp()
        await wait { sender.states.count > 1 }
        #expect(second.activities.isOn)
        #expect(sender.starts == 1)
        // It was swiped away while the app was closed.
        sender.showing = 0
        let third = await makeApp()
        await wait { !third.activities.isOn }
        #expect(!third.activities.isOn)
        #expect(sender.starts == 1)
    }

    @Test func turnsItselfOffAfterAnHour() async {
        defaults.set(true, forKey: "settings.liveActivitiesOn")
        defaults.set(Date.now.addingTimeInterval(-LiveActivities.limit - 1), forKey: SampleLoop.startKey)
        sender.showing = 1
        let late = await makeApp()
        #expect(!late.activities.isOn)
        #expect(sender.showing == 0)

        // Almost an hour ago, so it happens while the app is running.
        defaults.set(true, forKey: "settings.liveActivitiesOn")
        defaults.set(Date.now.addingTimeInterval(-LiveActivities.limit + 2), forKey: SampleLoop.startKey)
        sender.showing = 1
        let running = await makeApp()
        #expect(running.activities.isOn)
        await wait { !running.activities.isOn }
        await running.activities.settle()
        #expect(sender.showing == 0)
    }

    @Test func clearsUpWhatIsLeftOver() async {
        sender.showing = 1
        _ = await makeApp()
        #expect(sender.showing == 0)
    }

    @Test func followsMySeries() async {
        let app = await makeApp()
        app.activities.turnOn()
        app.settings.setFollowing(.gtwc, false)
        await wait { sender.states.last?.count == 1 }
        #expect(sender.states.last?.map(\.name) == ["Austria"])
        app.settings.setFollowing(.f1, false)
        await wait { sender.showing == 0 }
        #expect(app.activities.isOn)
        app.settings.setFollowing(.gtwc, true)
        await wait { sender.showing == 1 }
        #expect(sender.states.last?.map(\.name) == ["Spa"])
        #expect(sender.states.last?.first?.phase == .racing)
    }

    @Test func followsMyColors() async {
        let app = await makeApp()
        app.activities.turnOn()
        await app.activities.settle()
        app.settings.palette.set(SeriesSwatch.pink.color, for: .f1)
        await wait { sender.palettes.last == app.settings.palette }
        #expect(sender.palettes.last?.name(of: .f1) == "pink")
        #expect(sender.starts == 1)
    }

    @Test func alertsOnceForTheSafetyCar() async {
        let app = await makeApp()
        app.activities.turnOn()
        await app.activities.settle()
        for seconds in [5.0, 35, 115, 127, 139, 163, 175, 515, 605, 727, 739] { await go(app, to: seconds) }
        #expect(sender.alerts == 1)
        #expect(sender.states.contains { $0.first?.isSafetyCar == true })
        #expect(sender.states.allSatisfy { $0.count < 2 || !$0[1].isSafetyCar })
    }

    /// Nothing that is sent can give the order away, in any phase.
    @Test func hiddenMeansNoNames() async throws {
        let app = await makeApp(hides: true)
        app.activities.turnOn()
        await app.activities.settle()
        let names = app.library.liveRaces.flatMap(\.cars).flatMap { [$0.name, $0.team] }
        for seconds in [5.0, 40, 130, 520] {
            await go(app, to: seconds)
            let races = try #require(sender.states.last)
            let text = String(decoding: try JSONEncoder().encode(races), as: UTF8.self)
                + races.map { "\($0.finish) \($0.leads ?? "") \($0.spoken)" }.joined()
            for name in names { #expect(!text.contains(name)) }
        }
        #expect(sender.states.last?.first?.finish == "Austria has finished")
        await app.showLiveOrder(of: "f1-2026-austria")
        #expect(sender.states.last?.first?.finish == "Russell wins")
        #expect(sender.states.last?.last?.top.isEmpty == true)
    }

    /// Hide results is on in a new app too, before anyone touched it.
    @Test func hiddenFromTheStart() async {
        let app = AppModel(defaults: defaults, activitySender: sender)
        await app.load()
        #expect(app.privacy.isHiding)
        #expect(app.activityRaces.allSatisfy { $0.isHidden && $0.top.isEmpty })
    }

    @Test func wordsAndSize() async throws {
        let app = await makeApp()
        clock.seconds = 127
        app.live.refresh()
        let races = app.activityRaces
        #expect(races.map(\.progress) == ["Lap 40 of 71", "39 min to go"])
        #expect(races[0].spoken == "Austria, lap 40 of 71, safety car")
        #expect(races[1].leads == "Lionspeed leads")
        #expect((0..<3).map(races[0].value) == ["Leader", "+0.6s", "+1.1s"])
        let size = try JSONEncoder().encode(RaceActivityAttributes.ContentState(races: races)).count
        #expect(size < 4000)
        #expect(races[0].link.flatMap(AppLink.init) == .live("f1-2026-austria"))
    }

    @Test func linkOpensTheLiveRace() async throws {
        var dependencies = AppDependencies.live
        dependencies.dateProvider = clock
        let app = AppModel(dependencies: dependencies, defaults: defaults, activitySender: sender)
        // From a cold start the races are not there yet.
        app.open(try #require(URL(string: "staccata://live/gtwc-2026-spa-24h")))
        #expect(app.shell.currentRoute == nil)
        await app.load()
        #expect(app.shell.currentRoute == .liveRace(weekendID: "gtwc-2026-spa-24h"))
    }
}
