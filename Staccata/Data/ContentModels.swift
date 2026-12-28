//
//  ContentModels.swift
//  Staccata
//

import CoreGraphics
import Foundation

// MARK: - Weekends

/// Display details for one weekend, as stored in weekends.json.
nonisolated struct WeekendDetail: Decodable, Sendable {
    let weekendId: String
    let title: String
    let shortTitle: String
    let circuitImage: String?
    let place: String
    let venueShort: String
    let firstDay: String
    let lastDay: String
    let raceEndET: Date?
    let watchName: String?
    let watchURL: URL?
}

nonisolated struct WeekendsFile: Decodable, Sendable {
    let weekends: [WeekendDetail]
}

/// Where to watch a race.
nonisolated struct WatchLink: Hashable, Sendable {
    let name: String
    let url: URL
}

/// A race weekend: the sessions from the schedule joined with the display details.
nonisolated struct RaceWeekend: Identifiable, Hashable, Sendable {
    let id: String
    let series: Series
    let title: String
    let shortTitle: String
    let circuitImage: String?
    /// `nil` when nothing is known about the place.
    let place: String?
    let venueShort: String?
    let firstDay: Date
    let lastDay: Date
    let raceEnd: Date
    /// `false` when `raceEnd` is only a guess and should not be shown.
    let raceEndIsKnown: Bool
    let watch: WatchLink?
    /// Sorted by start time.
    let sessions: [RaceSession]

    /// The main race, which is the last one when a weekend has two.
    var race: RaceSession? { sessions.last { $0.kind == .race } }
    var raceStart: Date { race?.start ?? lastDay }

    /// True for races that end on a later day than they start, such as a 24 hour race.
    var runsOvernight: Bool { !RaceTime.isSameDay(raceStart, raceEnd) }

    func isRacing(at now: Date) -> Bool { raceStart <= now && now < raceEnd }
}

/// One line in a day or weekend list. A 24 hour race has two, "Start" and "Finish".
nonisolated struct SessionEntry: Identifiable, Hashable, Sendable {
    let id: String
    let weekend: RaceWeekend
    let label: String
    let time: Date
    let isRace: Bool
}

extension RaceWeekend {
    nonisolated var entries: [SessionEntry] {
        sessions.flatMap { session -> [SessionEntry] in
            if session.id == race?.id, runsOvernight {
                return [
                    SessionEntry(id: session.id, weekend: self, label: "Start", time: session.start, isRace: true),
                    SessionEntry(id: session.id + "-finish", weekend: self, label: "Finish", time: raceEnd, isRace: true)
                ]
            }
            return [SessionEntry(
                id: session.id, weekend: self, label: label(for: session), time: session.start, isRace: session.kind == .race
            )]
        }
    }

    /// "Qualifying", or "Qualifying 2" when a weekend has more than one of a kind.
    nonisolated func label(for session: RaceSession) -> String {
        let same = sessions.filter { $0.kind == session.kind }
        guard same.count > 1, let index = same.firstIndex(of: session) else { return session.kind.label }
        return "\(session.kind.label) \(index + 1)"
    }
}

// MARK: - Live races

nonisolated enum Tyre: String, Decodable, Hashable, Sendable {
    case medium = "M"
    case hard = "H"
    case soft = "S"

    var name: String {
        switch self {
        case .medium: "medium"
        case .hard: "hard"
        case .soft: "soft"
        }
    }
}

nonisolated struct LiveCar: Decodable, Hashable, Identifiable, Sendable {
    let name: String
    let team: String
    var gap: Double
    let gapChangePerLap: Double
    let startTyre: Tyre?
    let stopLap: Int?
    let secondTyre: Tyre?
    let lastLap: String?
    let bestLap: String?

    var id: String { name }

    func tyre(onLap lap: Int) -> Tyre? {
        if let stopLap, lap >= stopLap { return secondTyre }
        return startTyre
    }

    func tyreAge(onLap lap: Int) -> Int {
        if let stopLap, lap >= stopLap { return lap - stopLap }
        return lap
    }
}

nonisolated struct LiveUpdate: Decodable, Hashable, Identifiable, Sendable {
    let when: String
    let title: String
    let detail: String

    var id: String { when + title }
}

/// The first and the last lap of something.
nonisolated struct LapSpan: Decodable, Sendable {
    let from: Int
    let to: Int

    var laps: ClosedRange<Int> { from...max(from, to) }
}

nonisolated struct LiveRace: Decodable, Identifiable, Sendable {
    enum Mode: String, Decodable, Sendable {
        case laps
        case time
    }

    let weekendId: String
    let mode: Mode
    let lap: Int?
    let totalLaps: Int?
    let minutesLeft: Int?
    let durationHours: Int?
    let finishLabel: String?
    let lapSeconds: Double
    let leaderFraction: Double
    let safetyCar: LapSpan?
    let cars: [LiveCar]
    let updates: [LiveUpdate]

    var id: String { weekendId }
}

nonisolated struct LiveFile: Decodable, Sendable {
    let races: [LiveRace]
}

nonisolated struct CircuitPathsFile: Decodable, Sendable {
    let circuits: [String: [CGPoint]]
}

// MARK: - Race page

nonisolated struct RaceWeather: Decodable, Hashable, Sendable {
    let headline: String
    let summary: String
    let hours: [String]
    let temperatureF: [Double]
    let rainPercent: [Double]
    let scaleLow: Double
    let scaleHigh: Double
    let wind: String
    let source: String
}

nonisolated struct RaceFact: Decodable, Hashable, Sendable {
    let value: String
    let label: String

    init(from decoder: any Decoder) throws {
        var container = try decoder.unkeyedContainer()
        value = try container.decode(String.self)
        label = try container.decode(String.self)
    }
}

nonisolated struct WatchFor: Decodable, Hashable, Sendable {
    let icon: String
    let title: String
    let detail: String
}

nonisolated struct RaceDetail: Decodable, Sendable {
    let weekendId: String
    let weather: RaceWeather?
    let facts: [RaceFact]
    let watch: [WatchFor]
}

nonisolated struct RaceDetailsFile: Decodable, Sendable {
    let details: [RaceDetail]
}

// MARK: - Results

nonisolated struct Finisher: Decodable, Hashable, Identifiable, Sendable {
    let position: Int
    let name: String
    let team: String
    let gapSeconds: Double?
    /// "+1 lap", for cars that were not on the lead lap.
    let gapText: String?
    let points: Int?
    let qualified: Int?

    var id: Int { position }

    /// "+6.3s" or "+1 lap". `nil` for the winner, and when the gap is not known.
    var gap: String? { position == 1 ? nil : gapSeconds.map(GapText.gap) ?? gapText }
}

/// One thing that decided the race for the winner.
nonisolated struct Reason: Decodable, Hashable, Sendable {
    let title: String
    let detail: String
}

nonisolated struct ResultFact: Decodable, Hashable, Sendable {
    let label: String
    let value: String
    let detail: String
}

nonisolated struct StoryMoment: Decodable, Hashable, Sendable {
    /// "Lap 43", "Start" or "4 AM".
    let when: String
    let title: String
    let detail: String
}

nonisolated struct Retirement: Decodable, Hashable, Identifiable, Sendable {
    let name: String
    let team: String
    let reason: String
    let laps: Int?

    var id: String { name }
}

nonisolated struct PointsRow: Decodable, Hashable, Sendable {
    let name: String
    let points: Int
}

/// A finished race. Whatever is not known is `nil` or empty, and the screens leave it out.
nonisolated struct RaceResult: Decodable, Hashable, Identifiable, Sendable {
    let id: String
    let series: Series
    let group: String
    let date: String
    let tileTitle: String
    let tileWinner: String
    let tileDetail: String
    let tileMargin: String
    let title: String
    let seriesLabel: String
    let winner: String
    let winnerDetail: String
    let winningTime: String
    /// The winner's car number, so it must not be shown while the result is hidden.
    let numberImage: String
    let circuitImage: String?
    let winnerName: String
    let winLine: String
    let winDetail: String
    let barTitle: String
    let barDetail: String
    let driversInCar: Int
    let reasons: [Reason]
    let facts: [ResultFact]
    let story: [StoryMoment]
    let finishers: [Finisher]
    let retired: [Retirement]
    let showAllLabel: String
    let pointsTitle: String?
    let pointsAfter: [PointsRow]
    /// Where the facts came from. Not shown in the app.
    let sources: [URL]

    /// "June", from "June 7".
    var month: String { date.components(separatedBy: " ").first ?? date }

    /// The winning time to one decimal, "2:23:31.2", or the distance as it is, "381 laps".
    var shortWinningTime: String {
        var parts = winningTime.components(separatedBy: ":")
        guard parts.count > 1, let last = parts.last, let seconds = Double(last) else { return winningTime }
        // Never rounds up to 60 seconds.
        let tenths = min(599, Int((seconds * 10).rounded()))
        parts[parts.count - 1] = "\(tenths < 100 ? "0" : "")\(tenths / 10).\(tenths % 10)"
        return parts.joined(separator: ":")
    }
}

nonisolated struct ResultsFile: Decodable, Sendable {
    let results: [RaceResult]
}

nonisolated struct StandingRow: Decodable, Hashable, Identifiable, Sendable {
    let position: Int
    let name: String
    let team: String
    let points: Int

    var id: Int { position }
}

nonisolated struct Standings: Decodable, Hashable, Identifiable, Sendable {
    let series: Series
    let after: String
    let rows: [StandingRow]

    var id: Series { series }
}

nonisolated struct StandingsFile: Decodable, Sendable {
    let standings: [Standings]
}

// MARK: - News

nonisolated struct NewsFilter: Decodable, Hashable, Identifiable, Sendable {
    let series: Series
    let label: String

    var id: String { label }

    enum CodingKeys: String, CodingKey {
        case series = "id"
        case label
    }
}

nonisolated struct NumberedPoint: Decodable, Hashable, Sendable {
    let number: Int
    let title: String
    let detail: String
}

nonisolated enum ArticleBlock: Decodable, Hashable, Sendable {
    case paragraph(String)
    case heading(String)
    case card([NumberedPoint])
    case raceLink(weekendID: String)

    enum CodingKeys: String, CodingKey {
        case p, h, card, raceLink
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let text = try container.decodeIfPresent(String.self, forKey: .p) {
            self = .paragraph(text)
        } else if let text = try container.decodeIfPresent(String.self, forKey: .h) {
            self = .heading(text)
        } else if let points = try container.decodeIfPresent([NumberedPoint].self, forKey: .card) {
            self = .card(points)
        } else {
            self = .raceLink(weekendID: try container.decode(String.self, forKey: .raceLink))
        }
    }
}

/// A numbered corner on a track picture. `x` and `y` are fractions of its width and height, from the top left.
nonisolated struct CornerMark: Decodable, Hashable, Sendable {
    let number: Int
    let x: Double
    let y: Double
}

nonisolated struct Article: Decodable, Identifiable, Sendable {
    let id: String
    let title: String
    let byline: String
    let shortByline: String
    let circuitImage: String
    let marks: [CornerMark]
    /// The two lines of the small bar.
    let barTitle: String
    let barDetail: String
    let intro: String
    let body: [ArticleBlock]
}

nonisolated struct Headline: Decodable, Hashable, Identifiable, Sendable {
    let series: Series
    let title: String
    let source: String
    /// "2026-06-27"
    let date: String
    let circuitImage: String?
    /// The ID of the result that this headline gives away.
    let givesAway: String?
    let url: URL

    var id: URL { url }
}

nonisolated struct NewsFile: Decodable, Sendable {
    let filters: [NewsFilter]
    let lead: Article
    let headlines: [Headline]
}

// MARK: - Search

/// Where a search item leads, decoded from strings such as "race:f1-2026-britain".
nonisolated enum SearchDestination: Decodable, Hashable, Sendable {
    case weekend(id: String)
    case standings(Series)
    case schedule

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        let parts = text.split(separator: ":", maxSplits: 1).map(String.init)
        switch (parts.first, parts.count) {
        case ("schedule", 1):
            self = .schedule
        case ("liveRace", 2), ("race", 2):
            self = .weekend(id: parts[1])
        case ("standings", 2):
            guard let series = Series(rawValue: parts[1]) else { fallthrough }
            self = .standings(series)
        default:
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown destination: \(text)")
        }
    }
}

nonisolated struct SearchItem: Decodable, Hashable, Identifiable, Sendable {
    let title: String
    let subtitle: String
    let image: String
    let opens: SearchDestination

    var id: String { title }
}

nonisolated struct SeriesTile: Decodable, Hashable, Identifiable, Sendable {
    let series: Series
    let label: String
    let image: String
    let opens: SearchDestination
    let wide: Bool

    var id: Series { series }
}

nonisolated struct CircuitCard: Decodable, Hashable, Identifiable, Sendable {
    let title: String
    let image: String
    let opens: SearchDestination

    var id: String { title }
}

nonisolated struct SearchFile: Decodable, Sendable {
    let placeholder: String
    let recentSample: [String]
    let items: [SearchItem]
    let seriesTiles: [SeriesTile]
    let circuits: [CircuitCard]
}
