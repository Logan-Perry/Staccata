//
//  WidgetTests.swift
//  StaccataTests
//

import Foundation
import Testing
@testable import Staccata

@MainActor
struct WidgetTests {
    private let season: Season
    private let races: [LiveRace]
    private let loop: SampleLoop
    private let start = Date(timeIntervalSinceReferenceDate: 800_000_000)

    init() async throws {
        season = try await Season.load(
            races: BundledJSONRaceRepository(), details: BundledJSONWeekendRepository(), results: BundledJSONResultsRepository()
        )
        races = try await BundledJSONLiveRaceRepository().liveRaces()
        loop = SampleLoop(start: start, race: races.first { $0.mode == .laps })
    }

    private func state(
        at seconds: Double, followed: Set<Series> = Set(Series.allCases), order: [Series] = Series.allCases, hidden: Set<String> = []
    ) -> WidgetState {
        WidgetState(
            season: season, races: races, moment: loop.moment(at: start.addingTimeInterval(seconds)), followed: followed,
            order: order, helmet: HelmetPaint(), hides: hidden.contains
        )
    }

    @Test func thirtyEntriesInAnHour() {
        let dates = loop.widgetDates(from: start.addingTimeInterval(130))
        #expect(dates.count == 30)
        #expect(dates.prefix(6).map { $0.timeIntervalSince(start) } == [120, 240, 360, 510, 600, 720])
        #expect(dates == dates.sorted())
        #expect((dates.last?.timeIntervalSince(start) ?? 0) >= 3600)
    }

    @Test func duringTheRaces() throws {
        let now = state(at: 0)
        #expect(now.main?.spokenName == "Austria")
        #expect(now.next?.spokenName == "The Glen")
        #expect(now.day?.races.map(\.spokenName) == ["Austria", "Spa", "The Glen", "Sonoma"])
        #expect(now.day?.races.map(now.time) == ["Ends around 10:30", "Ends 10:30", "12:10 PM", "3:30 PM"])
        let glen = try #require(now.next)
        #expect(now.status(of: glen) == "in 2 h 29 min")
        #expect(now.shortCountdown(to: glen) == "2:29")
        #expect(now.rain(at: glen) == "Rain likely after 4 PM")
        #expect(now.daysToGo == "7 days")
        #expect(now.coming?.races.map(\.spokenName) == ["Britain", "Mid-Ohio", "Chicagoland"])
        #expect(now.spoken(glen) == "The Glen starts in 2 h 29 min")
    }

    /// The race is over, the next one moves up, and nobody is told who won.
    @Test func afterTheFinish() {
        let now = state(at: 510)
        #expect(RaceTime.time(now.now) == "10:30 AM")
        #expect(now.live.isEmpty)
        #expect(now.main?.spokenName == "The Glen")
        #expect(now.day?.races.map(now.time).filter { $0 == "Finished" }.count == 2)
        #expect(!now.spokenDay.contains("Russell"))
        #expect(now.result?.id == "road")
    }

    /// The same time as in the app at the same moment.
    @Test(arguments: [0.0, 120, 240, 360]) func agreesWithTheApp(seconds: Double) {
        #expect(state(at: seconds).now == loop.moment(at: start.addingTimeInterval(seconds)).now)
    }

    @Test func hiddenResult() throws {
        let hidden = state(at: 0, hidden: ["road"])
        #expect(hidden.isResultHidden)
        let result = try #require(hidden.result)
        for finisher in result.finishers { #expect(!hidden.spokenResult.contains(finisher.name)) }
        #expect(state(at: 0).spokenResult == "Road America: 1, Lundgaard; 2, Malukas; 3, Power")
    }

    @Test func followsMyOrder() {
        let gtFirst = state(at: 0, order: [.gtwc, .f1, .wec, .imsa, .indycar, .nascar])
        #expect(gtFirst.main?.spokenName == "Spa")
        #expect(gtFirst.live.map(\.spokenName) == ["Spa", "Austria"])
        #expect(gtFirst.day?.races.map(\.spokenName) == ["Spa", "Austria", "The Glen", "Sonoma"])
    }

    @Test func followsMySeries() {
        #expect(state(at: 0, followed: [.f1]).result?.id == "barca")
        #expect(state(at: 0, followed: [.gtwc]).main?.spokenName == "Spa")
        // Nothing today: the next day with races stands in.
        let indy = state(at: 0, followed: [.indycar])
        #expect(indy.day?.races.map(\.spokenName) == ["Mid-Ohio"])
        #expect(indy.main?.spokenName == "Mid-Ohio")
    }

    @Test func linksSurviveTheTrip() throws {
        let monday = RaceWeek.monday(of: FixedDateProvider.defaultDate)
        for link in [AppLink.live("a-1"), .race("f1-2026-austria"), .weekend(monday), .result("road"), .standings(.indycar), .profile] {
            #expect(AppLink(try #require(link.url)) == link)
        }
        #expect(AppLink(try #require(URL(string: "https://example.com/race/a"))) == nil)
    }

    @Test func linksOpenTheRightTab() async throws {
        let app = AppModel.preview()
        await app.load()
        let monday = RaceWeek.monday(of: app.now)
        app.shell.select(.news)
        for (link, tab, route) in [
            (AppLink.race("f1-2026-austria"), AppTab.today, Route.liveRace(weekendID: "f1-2026-austria")),
            (.race("f1-2026-britain"), .today, .race(weekendID: "f1-2026-britain")),
            (.weekend(monday), .schedule, .weekend(monday)),
            (.result("road"), .results, .result(id: "road")),
            (.profile, .today, .profile)
        ] {
            app.open(try #require(link.url))
            #expect(app.shell.tab == tab)
            #expect(app.shell.paths[tab] == [route])
        }
        app.open(try #require(AppLink.standings(.indycar).url))
        #expect(app.shell.tab == .results)
        #expect(app.shell.paths[.results] == [])
        #expect(app.shell.standingsSeries == .indycar)
    }
}
