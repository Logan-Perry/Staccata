//
//  SeriesOrderTests.swift
//  StaccataTests
//

import Foundation
import Testing
@testable import Staccata

@MainActor
struct SeriesOrderTests {
    private func makeApp() async -> AppModel {
        let app = AppModel.preview()
        await app.load()
        return app
    }

    // MARK: Saving

    @Test func survivesARestart() throws {
        let name = "test.order.\(UUID().uuidString)", defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = AppSettings(defaults: defaults)
        #expect(settings.seriesOrder == Series.allCases)
        settings.move(.gtwc, by: -1)
        #expect(AppSettings(defaults: defaults).seriesOrder == [.f1, .wec, .imsa, .indycar, .gtwc, .nascar])
        // Off and on again, it keeps its place.
        settings.setFollowing(.gtwc, false)
        #expect(AppSettings(defaults: defaults).seriesOrder[4] == .gtwc)
    }

    @Test func unknownAndMissingSeries() {
        #expect(Series.order(from: ["MOTOGP", "GTWC", "F1", "GTWC"]) == [.gtwc, .f1, .wec, .imsa, .indycar, .nascar])
        #expect(Series.order(from: []) == Series.allCases)
    }

    @Test func stopsAtTheEnds() async {
        let settings = await makeApp().settings
        settings.move(.f1, by: -1)
        settings.move(.gtwc, by: 1)
        #expect(settings.seriesOrder == Series.allCases)
    }

    // MARK: Where it counts

    @Test func higherSeriesGoesFirst() async {
        let app = await makeApp()
        #expect(app.liveWeekends.map(\.spokenName) == ["Austria", "Spa"])
        app.settings.seriesOrder = [.gtwc, .f1, .wec, .imsa, .indycar, .nascar]
        #expect(app.liveWeekends.map(\.spokenName) == ["Spa", "Austria"])
        #expect(app.activityRaces.map(\.name) == ["Spa", "Austria"])
        #expect(LiveBarRaces(app.liveWeekends).shown.first?.spokenName == "Spa")
        app.settings.seriesOrder = Series.allCases
        #expect(app.liveWeekends.map(\.spokenName) == ["Austria", "Spa"])
    }

    /// NASCAR and IMSA race later today. Being the most important does not make them live.
    @Test func liveGoesBeforeWhatHasNotStarted() async {
        let app = await makeApp()
        app.settings.seriesOrder = [.nascar, .imsa, .gtwc, .f1, .wec, .indycar]
        let today = app.weekends.today(live: app.liveWeekends, now: app.now)
        #expect(today.map(\.spokenName) == ["Spa", "Austria", "The Glen", "Sonoma"])
    }

    @Test func scheduleStaysInTheOrderOfTime() async {
        let app = await makeApp()
        let before = app.weekends
        app.settings.seriesOrder.reverse()
        #expect(app.weekends.map(\.raceStart) == before.map(\.raceStart))
        #expect(Set(app.weekends) == Set(before))
    }

    /// No two races in our data do, so these are made up.
    @Test func decidesWhenTwoStartTogether() {
        func race(_ id: String, _ series: Series, hour: Double = 0) -> RaceWeekend {
            let start = Date(timeIntervalSinceReferenceDate: hour * 3600)
            // Without sessions it starts when its last day does.
            return RaceWeekend(
                id: id, series: series, title: id, shortTitle: id, circuitImage: nil, place: nil, venueShort: nil,
                firstDay: start, lastDay: start, raceEnd: start.addingTimeInterval(3600), raceEndIsKnown: true, watch: nil, sessions: []
            )
        }
        let races = [race("a", .f1), race("b", .gtwc), race("c", .gtwc, hour: -1)]
        #expect(races.byStart(order: Series.allCases).map(\.id) == ["c", "a", "b"])
        #expect(races.byStart(order: Series.allCases.reversed()).map(\.id) == ["c", "b", "a"])
        // The schedule keeps it that way.
        #expect(RaceWeek.all(races.byStart(order: Series.allCases.reversed())).flatMap(\.races).map(\.id) == ["c", "b", "a"])
    }

    // MARK: Dragging

    private func drag(_ index: Int, by distance: CGFloat, heights: [CGFloat] = Array(repeating: 50, count: 6)) -> RowDrag {
        var drag = RowDrag(order: Series.allCases, index: index, heights: heights)
        drag.distance = distance
        return drag
    }

    @Test func passesARowHalfway() {
        #expect(drag(5, by: -20).target == 5)
        #expect(drag(5, by: -30).target == 4)
        #expect(drag(0, by: 80).target == 2)
        #expect(drag(5, by: -9000).target == 0)
        #expect(drag(0, by: 9000).target == 5)
        #expect(drag(5, by: -180).result == [.f1, .gtwc, .wec, .imsa, .indycar, .nascar])
        #expect(drag(0, by: 80).result == [.wec, .imsa, .f1, .indycar, .nascar, .gtwc])
    }

    /// With large text some names take two lines.
    @Test(arguments: [(0, 130.0), (5, -190), (2, 95), (3, -60), (1, 9000)])
    func landsWhereTheListPutsIt(index: Int, distance: Double) {
        let heights: [CGFloat] = [60, 50, 50, 50, 60, 110]
        var drag = drag(index, by: distance, heights: heights)
        drag.settle()
        let result = drag.result
        func top(_ order: [Series], _ row: Int) -> CGFloat {
            order.prefix(row).reduce(0) { $0 + heights[Series.allCases.rank(of: $1)] }
        }
        for (row, series) in Series.allCases.enumerated() {
            let shown = top(Series.allCases, row) + drag.offset(of: row)
            #expect(shown == top(result, result.rank(of: series)), "\(series)")
            #expect(drag.place(of: row) == result.rank(of: series))
        }
    }
}
