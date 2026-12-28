//
//  RaceWeek.swift
//  Staccata
//

import Foundation

/// Every race of one weekend, across the series.
nonisolated struct RaceWeek: Identifiable, Hashable, Sendable {
    /// The Monday before it.
    let id: Date
    /// By start time.
    let races: [RaceWeekend]

    /// The day the weekend is named after: the one with the most races, and the last of those.
    var mainDay: Date {
        let days = Dictionary(grouping: races) { RaceTime.startOfDay($0.raceStart) }
        return days.max { ($0.value.count, $0.key) < ($1.value.count, $1.key) }?.key ?? id
    }

    var end: Date { races.map(\.raceEnd).max() ?? id }

    /// A race on Monday still belongs to the weekend before it.
    static func monday(of date: Date) -> Date {
        let isMonday = RaceTime.calendar.component(.weekday, from: date) == 2
        return RaceTime.startOfWeek(isMonday ? RaceTime.adding(days: -1, to: date) : date)
    }

    /// The weekends have to be in order already. Grouping them keeps it.
    static func all(_ weekends: [RaceWeekend]) -> [RaceWeek] {
        Dictionary(grouping: weekends) { monday(of: $0.raceStart) }
            .map { RaceWeek(id: $0.key, races: $0.value) }
            .sorted { $0.id < $1.id }
    }

    /// "This weekend", "Next Sunday" or "July 12".
    func title(now: Date) -> String {
        switch RaceTime.days(from: Self.monday(of: now), to: id) {
        case 0: "This weekend"
        case 7: "Next \(RaceTime.weekday(mainDay))"
        default: RaceTime.monthDay(mainDay)
        }
    }

    /// "2 at once until 10:30" when races overlap, otherwise the day.
    func detail(now: Date) -> String {
        if let overlap = RaceOverlap.next(in: races, now: now) { return overlap.text(now: now, mainDay: mainDay) }
        let isNamed = [0, 7].contains(RaceTime.days(from: Self.monday(of: now), to: id))
        return isNamed ? RaceTime.monthDay(mainDay) : RaceTime.weekday(mainDay)
    }
}

/// A time when more than one race is on.
nonisolated struct RaceOverlap: Equatable, Sendable {
    /// The most races at the same moment.
    let count: Int
    let start: Date
    let end: Date

    /// The one that is on now, or the next. Races whose end is only a guess do not count.
    static func next(in races: [RaceWeekend], now: Date) -> RaceOverlap? {
        next(in: races.filter { $0.raceEndIsKnown && $0.raceEnd > $0.raceStart }.map { $0.raceStart..<$0.raceEnd }, now: now)
    }

    static func next(in ranges: [Range<Date>], now: Date) -> RaceOverlap? {
        let moments = Set(ranges.flatMap { [$0.lowerBound, $0.upperBound] }).sorted()
        var found: [RaceOverlap] = []
        for (from, to) in zip(moments, moments.dropFirst()) {
            let count = ranges.count { $0.lowerBound <= from && to <= $0.upperBound }
            guard count > 1 else { continue }
            if let last = found.last, last.end == from {
                found[found.count - 1] = RaceOverlap(count: max(last.count, count), start: last.start, end: to)
            } else {
                found.append(RaceOverlap(count: count, start: from, end: to))
            }
        }
        return found.first { $0.end > now }
    }

    func text(now: Date, mainDay: Date) -> String {
        if start <= now { return "\(count) at once until \(RaceTime.clock(end, near: now))" }
        let day = RaceTime.isSameDay(start, mainDay) ? "" : "\(RaceTime.shortWeekday(start)) "
        return "\(count) at once from \(day)\(RaceTime.shortTime(start))"
    }
}
