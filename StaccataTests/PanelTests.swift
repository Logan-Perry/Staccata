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

    @Test func stopsAtTheNearestPlace() {
        #expect(layout.stop(proposed: 60, current: 80) == 0)
        #expect(layout.stop(proposed: 300, current: 260) == 228)
        #expect(layout.stop(proposed: 500, current: 400) == 636)
    }

    @Test func flickNeverRunsOnIntoTheContent() {
        #expect(layout.stop(proposed: 4000, current: 300) == 636)
    }

    @Test func contentScrollsFreelyWhenUp() {
        #expect(layout.stop(proposed: 1234, current: 900) == 1234)
        // A flick back to the top stops there, and does not lower the panel.
        #expect(layout.stop(proposed: -500, current: 900) == 636)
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
        #expect(layout.stop(proposed: 0, current: 100) == layout.offset(.half))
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

    @Test func showsOnTheRightTabs() async {
        let app = await loaded()
        #expect(app.liveWeekends.count == 2)
        #expect(!app.showsLiveBar)
        app.shell.isTodayScrolled = true
        #expect(app.showsLiveBar)
        for tab in [AppTab.schedule, .results, .news] {
            app.shell.select(tab)
            #expect(app.showsLiveBar)
        }
        app.shell.select(.search)
        #expect(!app.showsLiveBar)
    }

    @Test func neverOnAnOpenedPage() async throws {
        let app = await loaded()
        app.shell.select(.schedule)
        let race = try #require(app.weekends.first { $0.raceStart > app.now })
        app.open(race)
        #expect(!app.showsLiveBar)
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
        app.shell.isTodayScrolled = true
        for tab in AppTab.allCases {
            app.shell.select(tab)
            #expect(!app.showsLiveBar)
        }
    }
}
