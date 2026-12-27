//
//  TodayRace.swift
//  Staccata
//

import Foundation

/// One of the three big lines under the race name.
struct TodayRow: Hashable {
    /// `nil` before a race, when there is no order yet.
    var position: Int?
    let label: String
    let value: String
    let spoken: String
}

/// What Today says about the race at the top. The same words go in the header and the small bar.
struct TodayRace {
    let weekend: RaceWeekend
    let live: LiveSnapshot?
    let detail: RaceDetail?
    let now: Date
    let hidesOrder: Bool

    var name: String { weekend.spokenName }

    /// The first part stands out, the second part follows after a comma.
    var status: (main: String, rest: String) {
        if let live {
            let main = live.isLaps ? "Live, \(live.progress.lowercased())" : "Live, \(live.progress)"
            let rest = live.isLaps ? live.remaining.lowercased() : "ends \(Self.clock(weekend.raceEnd, near: now))"
            return (main, rest)
        }
        if weekend.raceEnd <= now { return ("Finished", "ended \(RaceTime.time(weekend.raceEnd))") }
        if weekend.raceStart <= now { return ("On now", "ends \(Self.clock(weekend.raceEnd, near: now))") }
        if RaceTime.isSameDay(weekend.raceStart, now) {
            return ("Starts \(RaceTime.time(weekend.raceStart))", "ends \(RaceTime.time(weekend.raceEnd))")
        }
        return (RaceTime.fullDay(weekend.raceStart), RaceTime.time(weekend.raceStart))
    }

    var rows: [TodayRow] {
        if let live {
            return live.cars.prefix(3).enumerated().map { index, car in
                let gap = index == 0 ? "Leader" : GapText.gap(car.gap)
                let spokenGap = index == 0 ? "leader" : "plus \(GapText.spoken(car.gap))"
                return TodayRow(
                    position: index + 1, label: car.name, value: gap,
                    spoken: hidesOrder ? "Position \(index + 1), hidden" : "Position \(index + 1), \(car.name), \(spokenGap)"
                )
            }
        }
        var rows: [TodayRow] = []
        if weekend.raceStart > now { rows.append(line("Starts in", countdown)) }
        if weekend.raceStart > now, let weather = detail?.weather, let forecast = forecast(weather) {
            rows += forecast
        } else {
            rows += (detail?.facts ?? []).map { line($0.label, $0.value) }
        }
        return Array(rows.prefix(3))
    }

    /// One bar per lap, or per hour in a long race.
    var ticks: (done: Int, total: Int) {
        guard let live else { return (0, 0) }
        guard !live.isLaps, let hours = live.race.durationHours, hours >= 10 else { return (live.ticksDone, live.tickCount) }
        return (hours - Int((Double(live.minutesLeft) / 60).rounded(.up)), hours)
    }

    /// The second line of the small bar.
    var barLine: String {
        if let live {
            guard !hidesOrder, let leader = live.leader, live.cars.count > 1 else { return live.progress }
            return "\(leader.name) leads by \(GapText.length(live.cars[1].gap))"
        }
        return weekend.raceStart > now ? "Starts in \(countdown)" : status.main
    }

    /// "Ends around 10:30" or "12:10 PM". Only the end of a lap race is a guess.
    var timelineTime: String {
        if weekend.raceStart > now { return RaceTime.time(weekend.raceStart) }
        if weekend.raceEnd <= now { return "Finished" }
        return "Ends \(live?.isLaps == true ? "around " : "")\(Self.clock(weekend.raceEnd, near: now))"
    }

    /// What a tap on the race leads to.
    var hint: String {
        if live != nil { return "Opens the live race" }
        return weekend.raceEnd <= now ? "Opens the result" : "Opens the race"
    }

    private var countdown: String { RaceTime.countdown(from: now, to: weekend.raceStart) }

    private func line(_ label: String, _ value: String) -> TodayRow {
        TodayRow(label: label, value: value, spoken: "\(label), \(value)")
    }

    /// The hours in the forecast are one apart, and begin at the hour the race starts.
    private func forecast(_ weather: RaceWeather) -> [TodayRow]? {
        guard let degrees = weather.temperatureF.first, let rain = weather.rainPercent.first else { return nil }
        let start = line("At the start", "\(Int(degrees.rounded()))°, \(rain < 20 ? "dry" : "rain")")
        guard let wet = weather.rainPercent.firstIndex(where: { $0 >= 35 }) else { return [start, line("Rain", "Unlikely")] }
        let hour = weekend.raceStart.addingTimeInterval(Double(wet) * 3600)
        let fullHour = RaceTime.calendar.dateInterval(of: .hour, for: hour)?.start ?? hour
        return [start, line("Rain likely", "After \(RaceTime.shortTime(fullHour))")]
    }

    /// "10:30" when it is clear which half of the day is meant, otherwise "6:10 PM" or "Sunday, 10:30 AM".
    private static func clock(_ date: Date, near now: Date) -> String {
        guard RaceTime.isSameDay(date, now) else { return "\(RaceTime.weekday(date)), \(RaceTime.time(date))" }
        let isSameHalf = (RaceTime.hour(of: date, on: now) < 12) == (RaceTime.hour(of: now, on: now) < 12)
        return isSameHalf ? RaceTime.clock(date) : RaceTime.time(date)
    }
}

extension AppModel {
    func todayRace(_ weekend: RaceWeekend) -> TodayRace {
        TodayRace(
            weekend: weekend,
            live: isLive(weekend) ? live.snapshot(weekend.id) : nil,
            detail: library.detail(for: weekend.id),
            now: now,
            hidesOrder: privacy.hidesLive
        )
    }
}

extension RaceWeekend {
    /// "Spa" instead of "Spa 24 Hours", for use in a sentence.
    var spokenName: String { shortTitle.replacingOccurrences(of: " 24 Hours", with: "") }
}
