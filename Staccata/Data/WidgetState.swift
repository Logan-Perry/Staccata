//
//  WidgetState.swift
//  Staccata
//

import Foundation

/// Everything the widgets show at one moment, worked out from the same data and the same loop as the app.
nonisolated struct WidgetState: Sendable {
    let season: Season
    /// The time in the sample.
    let now: Date
    /// Weekends of followed series, by race start.
    let weekends: [RaceWeekend]
    /// What is on now, in the person's order.
    let live: [RaceWeekend]
    let helmet: HelmetPaint
    /// The newest result of a followed series. Never the race that has just finished in the sample.
    let result: RaceResult?
    let isResultHidden: Bool
    private let lapRaces: Set<String>

    init(
        season: Season, races: [LiveRace], moment: SampleLoop.Moment, followed: Set<Series>, order: [Series],
        helmet: HelmetPaint, hides: (String) -> Bool
    ) {
        self.season = season
        self.helmet = helmet
        now = moment.widgetNow
        weekends = season.weekends.filter { followed.contains($0.series) }.byStart(order: order)
        live = weekends.live(in: races, at: moment.widgetNow, order: order)
        lapRaces = Set(races.filter { $0.mode == .laps }.map(\.weekendId))
        result = season.results.first { followed.contains($0.series) }
        isResultHidden = result.map { hides($0.id) } ?? false
    }

    var next: RaceWeekend? { weekends.first { $0.raceStart > now } }

    /// The race that is on, or the next one.
    var main: RaceWeekend? { live.first ?? next }

    var coming: ComingDay? { weekends.comingDays(after: now).first }

    /// Today, or the next day with races.
    var day: ComingDay? {
        let today = weekends.today(live: live, now: now)
        return today.isEmpty ? coming : ComingDay(date: RaceTime.startOfDay(now), races: today)
    }

    var dayLink: AppLink? { day?.races.first.map { .weekend(RaceWeek.monday(of: $0.raceStart)) } }

    func isLive(_ race: RaceWeekend) -> Bool { live.contains(race) }

    // MARK: Words

    /// "Ends around 10:30", "12:10 PM" or "Finished".
    func time(of race: RaceWeekend) -> String {
        race.timelineTime(now: now, isLapRace: lapRaces.contains(race.id))
    }

    /// "2 h 29 min"
    func countdown(to race: RaceWeekend) -> String { RaceTime.countdown(from: now, to: race.raceStart) }

    /// "Ends around 10:30" or "in 2 h 29 min".
    func status(of race: RaceWeekend) -> String {
        race.raceStart > now ? "in \(countdown(to: race))" : time(of: race)
    }

    /// "12:10 PM", or "Sun, Jul 5, 10 AM" on another day.
    func start(of race: RaceWeekend) -> String {
        let isToday = RaceTime.isSameDay(race.raceStart, now)
        return isToday ? RaceTime.time(race.raceStart) : "\(RaceTime.shortDay(race.raceStart)), \(RaceTime.shortTime(race.raceStart))"
    }

    /// "Rain likely after 4 PM", only when it is.
    func rain(at race: RaceWeekend) -> String? {
        season.details[race.id]?.weather?.firstWetHour(raceStart: race.raceStart).map {
            $0 <= race.raceStart ? "Rain likely at the start" : "Rain likely after \(RaceTime.shortTime($0))"
        }
    }

    /// "2:29", or "7 d" when it is more than a day away.
    func shortCountdown(to race: RaceWeekend) -> String {
        let minutes = Int((race.raceStart.timeIntervalSince(now) / 60).rounded(.up))
        if minutes > 24 * 60 { return "\(max(1, RaceTime.days(from: now, to: race.raceStart))) d" }
        return "\(minutes / 60):\(minutes % 60 < 10 ? "0" : "")\(minutes % 60)"
    }

    /// Fills up during the last 12 hours before the start.
    func closeness(of race: RaceWeekend) -> Double {
        min(1, max(0, 1 - race.raceStart.timeIntervalSince(now) / (12 * 3600)))
    }

    /// "7 days"
    var daysToGo: String? {
        coming.map { day in
            let days = RaceTime.days(from: now, to: day.date)
            return days == 1 ? "1 day" : "\(days) days"
        }
    }

    // MARK: VoiceOver

    /// Every widget is one sentence.
    func spoken(_ race: RaceWeekend) -> String {
        let status = status(of: race)
        if isLive(race) { return "\(race.spokenName) is live, \(status.lowercasedFirst)" }
        return race.raceStart > now ? "\(race.spokenName) starts \(status)" : "\(race.spokenName), finished"
    }

    var spokenDay: String {
        guard let day else { return "No races" }
        let races = day.races.map { "\($0.spokenName), \($0.raceStart > now ? "starts " : "")\(time(of: $0).lowercasedFirst)" }
        return "\(RaceTime.isSameDay(day.date, now) ? "Races today" : day.name(now: now)): \(races.joined(separator: "; "))"
    }

    var spokenComing: String {
        guard let coming else { return "No races coming up" }
        let races = coming.races.map { "\($0.spokenName) at \(RaceTime.shortTime($0.raceStart))" }
        return "\(coming.name(now: now)), \(RaceTime.monthDay(coming.date)): \(races.joined(separator: ", "))"
    }

    var spokenResult: String {
        guard let result else { return "No results" }
        if isResultHidden { return "\(result.tileTitle), result hidden" }
        return "\(result.tileTitle): " + result.finishers.prefix(3).map { "\($0.position), \($0.name)" }.joined(separator: "; ")
    }
}

nonisolated extension Standings {
    var spoken: String {
        "\(series.label) standings: " + rows.prefix(3).map { "\($0.position), \($0.name), \($0.points) points" }.joined(separator: "; ")
    }
}

nonisolated extension String {
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}
