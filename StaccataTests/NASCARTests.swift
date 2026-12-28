//
//  NASCARTests.swift
//  StaccataTests
//

import Foundation
import Testing
import UIKit
@testable import Staccata

/// The sixth series has to be everywhere the others are.
@MainActor
struct NASCARTests {
    private func makeApp() async -> AppModel {
        let app = AppModel.preview()
        await app.load()
        return app
    }

    private func onlyNASCAR() async -> AppModel {
        let app = await makeApp()
        for series in Series.allCases where series != .nascar { app.settings.setFollowing(series, false) }
        return app
    }

    @Test func sixInEveryList() async {
        #expect(Series.allCases.map(\.label) == ["Formula 1", "WEC", "IMSA", "IndyCar", "NASCAR", "GT World Challenge"])
        #expect(Set(Series.markOrder) == Set(Series.allCases))
        #expect(Series.markOrder.count == Series.allCases.count)
        #expect(Set(Series.allCases.map(\.defaultSwatch)).count == Series.allCases.count)
        let app = await makeApp()
        #expect(app.library.search?.seriesTiles.map(\.series).count == Series.allCases.count)
        #expect(app.library.search?.seriesTiles.contains(where: \.wide) == false)
        for series in Series.allCases {
            #expect(app.library.weekends.contains { $0.series == series }, "\(series)")
            #expect(UIImage(named: "helmet-body-\(series.helmetBody)") != nil, "\(series)")
            #expect(UIImage(named: "timeline-bar-\(series.rawValue.lowercased())") != nil, "\(series)")
        }
    }

    @Test func todayItComesAfterTheLiveRaces() async throws {
        let app = await makeApp()
        let race = try #require(app.weekends.today(live: app.liveWeekends, now: app.now).last)
        #expect(race.title == "Toyota/Save Mart 350")
        #expect(RaceTime.time(race.raceStart) == "3:30 PM")
        #expect(!app.isLive(race))
    }

    @Test func aloneItFillsTheApp() async {
        let app = await onlyNASCAR()
        #expect(app.weekends.count == 16)
        #expect(app.results.map(\.id) == ["sandiego", "pocono", "michigan"])
        #expect(app.standings.map(\.series) == [.nascar])
        #expect(app.standings.first?.rows.first?.name == "Reddick")
        #expect(app.liveWeekends.isEmpty)
        #expect(!app.showsLiveBar)
        #expect(app.searchResults(for: "Daytona").contains { $0.title == "Daytona" })
    }

    @Test func newsKeepsTheWinnersSecret() async {
        let app = await onlyNASCAR()
        app.privacy.isHiding = true
        #expect(app.headlines.map(\.title) == ["Ty Gibbs takes pole at Sonoma"])
        #expect(app.hiddenHeadlines.count == 2)
        app.privacy.isHiding = false
        #expect(app.headlines.count == 3)
    }

    @Test func redSwapsWithFormulaOne() {
        var palette = SeriesPalette()
        palette.set(SeriesSwatch.red.color, for: .nascar)
        #expect(palette.name(of: .nascar) == "red")
        #expect(palette.name(of: .f1) == "sky")
    }

    /// Heim, Hill and others do not race for Cup points.
    @Test func missingPointsStayEmpty() async throws {
        let app = await makeApp()
        let winner = try #require(app.library.result("sandiego")?.finishers.first)
        #expect(winner.name == "Heim")
        #expect(winner.points == nil)
    }
}
