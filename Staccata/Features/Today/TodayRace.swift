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
    /// Who is where in a live race is part of Pro, and so is everything that happens in it.
    let isLocked: Bool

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
            if weekend.raceEndIsKnown { title.valueDetail = "ends \(RaceTime.clock(weekend.raceEnd, near: now))" }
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
                    spoken: hidesOrder || isLocked ? "Position \(index + 1), hidden" : "Position \(index + 1), \(car.name), \(spokenGap)"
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

    /// The newest thing that happened, or the weather before the start. Nothing that gives away a hidden order, or
    /// what only Pro shows.
    var note: RaceNote? {
        if let live {
            guard !hidesOrder, !isLocked, let newest = live.race.updates.first else { return nil }
            return RaceNote(title: newest.title, detail: newest.detail)
        }
        guard weekend.raceStart > now, let weather = detail?.weather else { return nil }
        return RaceNote(title: weather.headline, detail: weather.summary)
    }

    /// "Ends around 10:30" or "12:10 PM". Only the end of a lap race is a guess.
    var timelineTime: String { weekend.timelineTime(now: now, isLapRace: live?.isLaps == true) }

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
        let isLive = isLive(weekend)
        return TodayRace(
            weekend: weekend,
            live: isLive ? live.snapshot(weekend.id) : nil,
            detail: library.detail(for: weekend.id),
            now: now,
            hidesOrder: privacy.hidesLive(weekend.livePrivacyID),
            isLocked: isLive && !plan.isPro
        )
    }
}
