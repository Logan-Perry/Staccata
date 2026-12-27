//
//  RaceWeekTests.swift
//  StaccataTests
//

import Foundation
import Testing
@testable import Staccata

@MainActor
struct RaceWeekTests {
    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        RaceTime.calendar.date(from: DateComponents(year: 2026, month: 6, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    @Test func racesThatOnlyTouchDoNotOverlap() {
        #expect(RaceOverlap.next(in: [date(28, 9)..<date(28, 11), date(28, 11)..<date(28, 13)], now: date(28, 8)) == nil)
    }

    @Test func aRaceInsideAnother() {
        let overlap = RaceOverlap.next(in: [date(28, 9)..<date(28, 15), date(28, 10)..<date(28, 12)], now: date(28, 8))
        #expect(overlap == RaceOverlap(count: 2, start: date(28, 10), end: date(28, 12)))
        #expect(overlap?.text(now: date(28, 8), mainDay: date(28, 0)) == "2 at once from 10 AM")
        #expect(overlap?.text(now: date(28, 11), mainDay: date(28, 0)) == "2 at once until 12:00 PM")
    }

    /// Starts on Saturday evening and ends on Sunday morning, while another race is on.
    @Test func aRacePastMidnight() {
        let long = date(27, 22)..<date(28, 10, 30), sunday = date(28, 9)..<date(28, 10, 45)
        let overlap = RaceOverlap.next(in: [long, sunday], now: date(28, 9, 41))
        #expect(overlap == RaceOverlap(count: 2, start: date(28, 9), end: date(28, 10, 30)))
        #expect(overlap?.text(now: date(28, 9, 41), mainDay: date(28, 0)) == "2 at once until 10:30")
        // Two races that are both on when the day changes.
        let late = date(27, 23)..<date(28, 1)
        #expect(RaceOverlap.next(in: [long, late], now: date(27, 12)) == RaceOverlap(count: 2, start: date(27, 23), end: date(28, 1)))
    }

    @Test func threeAtOnceAndThenOver() {
        let ranges = [date(28, 9)..<date(28, 12), date(28, 10)..<date(28, 13), date(28, 11)..<date(28, 14)]
        #expect(RaceOverlap.next(in: ranges, now: date(28, 8)) == RaceOverlap(count: 3, start: date(28, 10), end: date(28, 13)))
        #expect(RaceOverlap.next(in: ranges, now: date(28, 13)) == nil)
    }

    /// Compares every weekend of the season with a check of every single minute.
    @Test func everyWeekendOfTheSeason() async {
        let app = AppModel.preview()
        await app.load()
        let weeks = RaceWeek.all(app.library.weekends)
        #expect(weeks.count > 10)
        for week in weeks {
            let races = week.races.filter(\.raceEndIsKnown)
            guard let start = races.map(\.raceStart).min(), let end = races.map(\.raceEnd).max() else { continue }
            let first = stride(from: 0, to: end.timeIntervalSince(start), by: 60)
                .map { start.addingTimeInterval($0) }
                .first { minute in races.count { $0.raceStart <= minute && minute < $0.raceEnd } > 1 }
            #expect(RaceOverlap.next(in: week.races, now: .distantPast)?.start == first, "\(week.title(now: app.now))")
        }
    }

    @Test func namesOfWeekends() async throws {
        let app = AppModel.preview()
        await app.load()
        let weeks = RaceWeek.all(app.weekends).filter { $0.end > app.now }
        let first = try #require(weeks.first)
        #expect(weeks.prefix(3).map { $0.title(now: app.now) } == ["This weekend", "Next Sunday", "July 12"])
        #expect(first.races.count == 3)
        #expect(first.detail(now: app.now) == "2 at once until 10:30")
    }

    @Test func mondayBelongsToTheWeekendBefore() {
        #expect(RaceWeek.monday(of: date(29, 15)) == RaceWeek.monday(of: date(28, 15)))
        #expect(RaceWeek.monday(of: date(30, 15)) != RaceWeek.monday(of: date(28, 15)))
    }
}
