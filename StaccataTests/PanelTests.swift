//
//  PanelTests.swift
//  StaccataTests
//

import CoreGraphics
import Testing
@testable import Staccata

struct PanelTests {
    private let layout = PanelLayout(height: 874, safeTop: 62, half: 520, headerHeight: 100)

    @Test func threePlaces() {
        #expect(layout.up == 112)
        #expect(layout.half == 520)
        #expect(layout.down == 748)
        #expect(layout.offset(.down) == 0)
        #expect(layout.offset(.half) == 228)
        #expect(layout.offset(.up) == 636)
    }

    /// The stops are at 0, 228 and 636.
    private func stop(from start: CGFloat, to current: CGFloat, speed: CGFloat, proposed: CGFloat = 4000) -> CGFloat {
        layout.stop(proposed: proposed, current: current, start: start, speed: speed)
    }

    @Test func stopsAtTheNearestPlace() {
        #expect(stop(from: 0, to: 80, speed: 0) == 0)
        #expect(stop(from: 228, to: 300, speed: 0) == 228)
        #expect(stop(from: 228, to: 450, speed: 0) == 636)
    }

    @Test func lightSwipeStopsAtTheNextPlace() {
        #expect(stop(from: 0, to: 60, speed: 900) == 228)
        #expect(stop(from: 228, to: 290, speed: 800) == 228)
        #expect(stop(from: 636, to: 600, speed: -500) == 228)
    }

    @Test func flickMovesOnePlace() {
        #expect(stop(from: 0, to: 130, speed: 5000) == 228)
        #expect(stop(from: 228, to: 260, speed: 1200) == 636)
        #expect(stop(from: 228, to: 190, speed: -1200) == 0)
        #expect(stop(from: 636, to: 500, speed: -5000) == 228)
        // Too short to be one.
        #expect(stop(from: 228, to: 240, speed: 1200) == 228)
    }

    @Test func fingerCanGoFurther() {
        #expect(stop(from: 0, to: 560, speed: 0) == 636)
        #expect(stop(from: 636, to: 40, speed: 0) == 0)
    }

    @Test func smallPullStaysUp() {
        #expect(stop(from: 636, to: 600, speed: 0) == 636)
        #expect(stop(from: 636, to: 570, speed: 0) == 228)
        #expect(stop(from: 636, to: 570, speed: 1500) == 636)
    }

    @Test func contentScrollsFreelyWhenUp() {
        #expect(stop(from: 800, to: 900, speed: 500, proposed: 1234) == 1234)
        // A flick back to the top stops there, and does not lower the panel.
        #expect(stop(from: 1000, to: 900, speed: -3000, proposed: -500) == 636)
        #expect(stop(from: 1000, to: 630, speed: -3000) == 636)
    }

    @Test func sceneMovesWithThePanel() {
        #expect(layout.raised(at: 228) == 0)
        #expect(layout.raised(at: 636) == 1)
        #expect(layout.raised(at: 2000) == 1)
        #expect(layout.lowered(at: 228) == 0)
        #expect(layout.lowered(at: 0) == 1)
    }

    /// With the largest text the header leaves no useful room between half open and down.
    @Test func veryHighHeaderHasTwoPlaces() {
        let layout = PanelLayout(height: 874, safeTop: 62, half: 520, headerHeight: 313)
        #expect(layout.down == layout.half)
        #expect(layout.lowered(at: 0) == 0)
        #expect(layout.stop(proposed: 0, current: 100, start: 100, speed: -3000) == layout.offset(.half))
    }

    /// Large text and small screens keep the places in order.
    @Test(arguments: [667.0, 844, 874, 956], [100.0, 260, 420])
    func placesStayInOrder(height: Double, header: Double) {
        let layout = PanelLayout(height: height, safeTop: 47, half: 520, headerHeight: header)
        #expect(layout.up <= layout.half)
        #expect(layout.half <= layout.down)
        #expect(layout.down <= height - header)
    }
}

@MainActor
struct LiveBarTests {
    private func loaded() async -> AppModel {
        let app = AppModel.preview()
        await app.load()
        return app
    }

    @Test func showsWithTheTabBar() async throws {
        let app = await loaded()
        #expect(app.liveWeekends.count == 2)
        for tab in AppTab.allCases {
            app.shell.select(tab)
            #expect(app.isLiveBarVisible)
        }
        app.open(try #require(app.weekends.first { $0.raceStart > app.now }))
        #expect(!app.isLiveBarVisible)
        app.shell.paths = [:]
        #expect(app.isLiveBarVisible)
    }

    /// Closing a live race goes back to where the first one was opened from.
    @Test func switchingLiveRacesDoesNotPileUp() async {
        let app = await loaded()
        app.shell.push(.profile)
        for weekend in app.liveWeekends + app.liveWeekends { app.shell.openLive(weekend.id) }
        #expect(app.shell.paths[.today]?.count == 2)
        #expect(app.shell.paths[.today]?.first == .profile)
    }

    @Test func countsWhatDoesNotFit() async throws {
        let app = await loaded()
        let all = app.weekends
        #expect(LiveBarRaces(Array(all.prefix(1))).more == 0)
        #expect(LiveBarRaces(Array(all.prefix(2))).shown.count == 2)
        let three = LiveBarRaces(Array(all.prefix(3)))
        #expect(three.shown.count == 2)
        #expect(three.more == 1)
    }

    @Test func nothingLiveMeansNoBar() async {
        let app = AppModel.preview(now: FixedDateProvider.quietDate)
        await app.load()
        for tab in AppTab.allCases {
            app.shell.select(tab)
            #expect(!app.isLiveBarVisible)
        }
    }
}
