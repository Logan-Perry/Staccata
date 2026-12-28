//
//  Season.swift
//  Staccata
//

import Foundation

/// The races, results and standings, put together. The app and the widgets both start from this.
nonisolated struct Season: Sendable {
    let weekends: [RaceWeekend]
    /// By weekend ID.
    let details: [String: RaceDetail]
    let results: [RaceResult]
    let standings: [Standings]
    /// Weekend ID to result ID.
    let resultIDs: [String: String]

    static func load(
        races: any RaceRepository, details: any WeekendRepository, results: any ResultsRepository
    ) async throws -> Season {
        let all = DateInterval(start: .distantPast, end: .distantFuture)
        let weekends = join(sessions: try await races.sessions(in: all), details: try await details.weekendDetails())
        let finished = try await results.results()
        return Season(
            weekends: weekends,
            details: Dictionary(try await details.raceDetails().map { ($0.weekendId, $0) }, uniquingKeysWith: { first, _ in first }),
            results: finished,
            standings: try await results.standings(),
            resultIDs: match(results: finished, weekends: weekends)
        )
    }

    /// Joins the schedule with the display details. Weekends without details use the session's own name.
    private static func join(sessions: [RaceSession], details: [WeekendDetail]) -> [RaceWeekend] {
        let detailByID = Dictionary(details.map { ($0.weekendId, $0) }, uniquingKeysWith: { first, _ in first })
        return Dictionary(grouping: sessions, by: \.weekendId).compactMap { id, sessions -> RaceWeekend? in
            let sessions = sessions.sorted { $0.start < $1.start }
            guard let first = sessions.first, let last = sessions.last, let series = first.series else { return nil }
            let detail = detailByID[id]
            let race = sessions.last { $0.kind == .race }
            // A weekend with two races names each session "Misano – Race 1". Keep only the event.
            let name = (race ?? last).name.components(separatedBy: " – Race").first ?? last.name
            let estimate = (race ?? last).start.addingTimeInterval(2 * 3600)
            return RaceWeekend(
                id: id,
                series: series,
                title: detail?.title ?? name,
                shortTitle: detail?.shortTitle ?? name,
                circuitImage: detail?.circuitImage,
                place: detail?.place,
                venueShort: detail?.venueShort,
                firstDay: detail.flatMap { RaceTime.day(from: $0.firstDay) } ?? RaceTime.startOfDay(first.start),
                lastDay: detail.flatMap { RaceTime.day(from: $0.lastDay) } ?? RaceTime.startOfDay(last.start),
                raceEnd: detail?.raceEndET ?? estimate,
                raceEndIsKnown: detail?.raceEndET != nil,
                watch: detail.flatMap { detail in
                    guard let name = detail.watchName, let url = detail.watchURL else { return nil }
                    return WatchLink(name: name, url: url)
                },
                sessions: sessions
            )
        }
        .sorted { ($0.raceStart, $0.id) < ($1.raceStart, $1.id) }
    }

    /// Results carry a series and a day, not a weekend ID.
    private static func match(results: [RaceResult], weekends: [RaceWeekend]) -> [String: String] {
        var ids: [String: String] = [:]
        for result in results {
            if let weekend = weekends.first(where: {
                $0.series == result.series && RaceTime.monthDay($0.lastDay) == result.date
            }) {
                ids[weekend.id] = result.id
            }
        }
        return ids
    }
}
