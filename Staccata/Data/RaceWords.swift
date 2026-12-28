//
//  RaceWords.swift
//  Staccata
//

import Foundation

/// How the app and its widgets talk about a race.
nonisolated extension RaceWeekend {
    /// "Spa" instead of "Spa 24 Hours", for use in a sentence.
    var spokenName: String { shortTitle.replacingOccurrences(of: " 24 Hours", with: "") }

    /// What `ResultsPrivacy` knows the order of a live race by.
    var livePrivacyID: String { "live-\(id)" }

    /// "Ends around 10:30" or "12:10 PM". Only the end of a lap race is a guess.
    func timelineTime(now: Date, isLapRace: Bool) -> String {
        if raceStart > now { return RaceTime.time(raceStart) }
        if raceEnd <= now { return "Finished" }
        return "Ends \(isLapRace ? "around " : "")\(RaceTime.clock(raceEnd, near: now))"
    }
}

nonisolated extension RaceTime {
    /// "10:30" when it is clear which half of the day is meant, otherwise "6:10 PM" or "Sunday, 10:30 AM".
    static func clock(_ date: Date, near now: Date) -> String {
        guard RaceTime.isSameDay(date, now) else { return "\(RaceTime.weekday(date)), \(RaceTime.time(date))" }
        let isSameHalf = (RaceTime.hour(of: date, on: now) < 12) == (RaceTime.hour(of: now, on: now) < 12)
        return isSameHalf ? RaceTime.clock(date) : RaceTime.time(date)
    }
}

nonisolated extension RaceWeather {
    /// Below this chance of rain it counts as dry, and from `likely` it probably rains.
    static let dry = 20.0
    static let likely = 35.0

    static func symbol(rain: Double) -> String {
        rain < dry ? "sun.max.fill" : rain < likely ? "cloud.fill" : "cloud.rain.fill"
    }

    /// The hours in the forecast are one apart, and begin at the hour the race starts.
    func firstWetHour(raceStart: Date) -> Date? {
        guard let index = rainPercent.firstIndex(where: { $0 >= Self.likely }) else { return nil }
        let hour = raceStart.addingTimeInterval(Double(index) * 3600)
        return RaceTime.calendar.dateInterval(of: .hour, for: hour)?.start ?? hour
    }
}

/// A day after today with races.
nonisolated struct ComingDay: Identifiable {
    let date: Date
    let races: [RaceWeekend]

    var id: Date { date }

    func name(now: Date) -> String {
        let weekday = RaceTime.weekday(date)
        return switch RaceTime.days(from: now, to: date) {
        case 7: "Next \(weekday)"
        case 14: "The \(weekday) after"
        default: weekday
        }
    }
}

// MARK: - Picking races

nonisolated extension [Series] {
    /// 0 for the most important one.
    func rank(of series: Series) -> Int { firstIndex(of: series) ?? count }
}

nonisolated extension [RaceWeekend] {
    /// The ones that are on now. The series that is higher in the person's order comes first, and of two races
    /// of the same series the one that finishes first. The only place that puts live races in order.
    func live(in races: [LiveRace], at now: Date, order: [Series]) -> [RaceWeekend] {
        let known = Set(races.map(\.weekendId))
        return filter { known.contains($0.id) && $0.isRacing(at: now) }.sorted { a, b in
            (order.rank(of: a.series), a.raceEnd, a.id) < (order.rank(of: b.series), b.raceEnd, b.id)
        }
    }

    /// By time. The person's order only decides between races that start at the same moment.
    func byStart(order: [Series]) -> [RaceWeekend] {
        sorted { ($0.raceStart, order.rank(of: $0.series), $0.id) < ($1.raceStart, order.rank(of: $1.series), $1.id) }
    }

    /// Races that run at some point today, with the live ones first.
    func today(live: [RaceWeekend], now: Date) -> [RaceWeekend] {
        live + filter { weekend in
            let isToday = RaceTime.isSameDay(weekend.raceStart, now) || RaceTime.isSameDay(weekend.raceEnd, now)
            return isToday && !live.contains(weekend)
        }
    }

    /// The days after today that have races.
    func comingDays(after now: Date) -> [ComingDay] {
        let tomorrow = RaceTime.adding(days: 1, to: RaceTime.startOfDay(now))
        let days = Dictionary(grouping: filter { $0.raceStart >= tomorrow }) { RaceTime.startOfDay($0.raceStart) }
        return days.keys.sorted().map { ComingDay(date: $0, races: days[$0] ?? []) }
    }
}
