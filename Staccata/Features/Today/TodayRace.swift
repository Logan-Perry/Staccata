//
//  TodayRace.swift
//  Staccata
//

import Foundation

/// One of the three rows on a race card.
struct TodayRow: Hashable {
    /// `nil` before a race, when there is no order yet.
    var position: Int?
    var symbol = ""
    let name: String
    let value: String
    let spoken: String
}

/// A title and a few words about a race.
struct RaceNote: Hashable {
    let title: String
    let detail: String
}

/// What the app says about a race on its card, in the timeline and on its page.
struct TodayRace {
    let weekend: RaceWeekend
    let live: LiveSnapshot?
    let detail: RaceDetail?
    let now: Date
    let hidesOrder: Bool

    var name: String { weekend.spokenName }

    /// "LIVE", "TODAY" or "SUNDAY".
    var chip: String {
        if live != nil { return "LIVE" }
        let isToday = RaceTime.isSameDay(weekend.raceStart, now) || weekend.isRacing(at: now)
        return isToday ? "TODAY" : RaceTime.weekday(weekend.raceStart).uppercased()
    }

    /// The name, and "Lap 32" of 71 or "12:10 PM" in 2 h 29 min.
    var title: PanelTitle {
        var title = PanelTitle(title: name, subtitle: weekend.title)
        if let live {
            title.value = live.progressValue
            title.valueDetail = live.progressRest
            title.spokenValue = live.spokenProgress
        } else if weekend.raceStart > now {
            title.value = RaceTime.shortTime(weekend.raceStart)
            title.valueDetail = "in \(countdown)"
        } else if weekend.raceEnd > now {
            title.value = "On now"
            if weekend.raceEndIsKnown { title.valueDetail = "ends \(Self.clock(weekend.raceEnd, near: now))" }
        } else {
            title.value = "Finished"
            title.valueDetail = RaceTime.monthDay(weekend.raceEnd)
        }
        return title
    }

    var rows: [TodayRow] {
        if let live {
            return live.cars.prefix(3).enumerated().map { index, car in
                let gap = index == 0 ? "Leader" : GapText.gap(car.gap)
                let spokenGap = index == 0 ? "leader" : "plus \(GapText.spoken(car.gap))"
                return TodayRow(
                    position: index + 1, name: car.name, value: gap,
                    spoken: hidesOrder ? "Position \(index + 1), hidden" : "Position \(index + 1), \(car.name), \(spokenGap)"
                )
            }
        }
        var rows: [TodayRow] = []
        if weekend.raceStart > now { rows.append(line("stopwatch", countdown, "Until the start")) }
        if weekend.raceStart > now, let weather = detail?.weather, let forecast = forecast(weather) {
            rows += forecast
        } else {
            rows += (detail?.facts ?? []).map { line($0.symbol, $0.value, $0.label) }
        }
        return Array(rows.prefix(3))
    }

    /// The newest thing that happened, or the weather before the start. Nothing that gives away a hidden order.
    var note: RaceNote? {
        if let live {
            guard !hidesOrder, let newest = live.race.updates.first else { return nil }
            return RaceNote(title: newest.title, detail: newest.detail)
        }
        guard weekend.raceStart > now, let weather = detail?.weather else { return nil }
        return RaceNote(title: weather.headline, detail: weather.summary)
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

    private func line(_ symbol: String, _ name: String, _ value: String) -> TodayRow {
        TodayRow(symbol: symbol, name: name, value: value, spoken: "\(name), \(value)")
    }

    private func forecast(_ weather: RaceWeather) -> [TodayRow]? {
        guard let degrees = weather.temperatureF.first, let rain = weather.rainPercent.first else { return nil }
        let start = line(
            RaceWeather.symbol(rain: rain), "\(Int(degrees.rounded()))°, \(rain < RaceWeather.dry ? "dry" : "rain")", "At the start"
        )
        guard let hour = weather.firstWetHour(raceStart: weekend.raceStart) else {
            return [start, line("cloud.fill", "Rain", "Unlikely")]
        }
        return [start, line("cloud.rain.fill", "Rain likely", "After \(RaceTime.shortTime(hour))")]
    }

    /// "10:30" when it is clear which half of the day is meant, otherwise "6:10 PM" or "Sunday, 10:30 AM".
    nonisolated static func clock(_ date: Date, near now: Date) -> String {
        guard RaceTime.isSameDay(date, now) else { return "\(RaceTime.weekday(date)), \(RaceTime.time(date))" }
        let isSameHalf = (RaceTime.hour(of: date, on: now) < 12) == (RaceTime.hour(of: now, on: now) < 12)
        return isSameHalf ? RaceTime.clock(date) : RaceTime.time(date)
    }
}

extension RaceWeather {
    /// Below this chance of rain it counts as dry, and from `likely` it probably rains.
    nonisolated static let dry = 20.0
    nonisolated static let likely = 35.0

    nonisolated static func symbol(rain: Double) -> String {
        rain < dry ? "sun.max.fill" : rain < likely ? "cloud.fill" : "cloud.rain.fill"
    }

    /// The hours in the forecast are one apart, and begin at the hour the race starts.
    nonisolated func firstWetHour(raceStart: Date) -> Date? {
        guard let index = rainPercent.firstIndex(where: { $0 >= Self.likely }) else { return nil }
        let hour = raceStart.addingTimeInterval(Double(index) * 3600)
        return RaceTime.calendar.dateInterval(of: .hour, for: hour)?.start ?? hour
    }
}

extension RaceFact {
    /// The symbol next to it in a row or a small card.
    nonisolated var symbol: String {
        switch label {
        case "Lap length": "point.topleft.down.to.point.bottomright.curvepath"
        case "Corners": "arrow.turn.up.right"
        case "Laps", "Races": "flag.checkered"
        case "Race length", "Each race": "clock"
        case "Cars": "car.side"
        default: "road.lanes"
        }
    }
}

extension AppModel {
    func todayRace(_ weekend: RaceWeekend) -> TodayRace {
        TodayRace(
            weekend: weekend,
            live: isLive(weekend) ? live.snapshot(weekend.id) : nil,
            detail: library.detail(for: weekend.id),
            now: now,
            hidesOrder: privacy.hidesLive(weekend.livePrivacyID)
        )
    }
}

extension RaceWeekend {
    /// "Spa" instead of "Spa 24 Hours", for use in a sentence.
    var spokenName: String { shortTitle.replacingOccurrences(of: " 24 Hours", with: "") }

    /// What `ResultsPrivacy` knows the order of a live race by.
    var livePrivacyID: String { "live-\(id)" }
}
