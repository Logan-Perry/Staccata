//
//  RaceLibrary.swift
//  Staccata
//

import CoreGraphics
import Foundation
import Observation

/// Everything the screens show, loaded once through the repositories.
@Observable
final class RaceLibrary {
    enum Phase { case loading, loaded, failed }

    private let dependencies: AppDependencies

    private(set) var phase: Phase = .loading
    private(set) var weekends: [RaceWeekend] = []
    private(set) var results: [RaceResult] = []
    private(set) var standings: [Standings] = []
    private(set) var news: NewsFile?
    private(set) var search: SearchFile?
    private(set) var liveRaces: [LiveRace] = []
    private(set) var circuitPaths: [String: [CGPoint]] = [:]
    private(set) var heroPaths: [String: [CGPoint]] = [:]
    private(set) var credits = Credits(text: "")
    private var details: [String: RaceDetail] = [:]
    /// Weekend ID to result ID.
    private var resultIDs: [String: String] = [:]

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    var now: Date { dependencies.dateProvider.now }

    func load() async {
        phase = .loading
        do {
            let season = DateInterval(start: .distantPast, end: .distantFuture)
            let sessions = try await dependencies.raceRepository.sessions(in: season)
            let display = try await dependencies.weekendRepository.weekendDetails()
            weekends = Self.join(sessions: sessions, details: display)
            details = Dictionary(
                try await dependencies.weekendRepository.raceDetails().map { ($0.weekendId, $0) },
                uniquingKeysWith: { first, _ in first }
            )
            results = try await dependencies.resultsRepository.results()
            standings = try await dependencies.resultsRepository.standings()
            news = try await dependencies.newsRepository.news()
            search = try await dependencies.searchRepository.search()
            liveRaces = try await dependencies.liveRaceRepository.liveRaces()
            circuitPaths = try await dependencies.liveRaceRepository.circuitPaths()
            heroPaths = try await dependencies.liveRaceRepository.heroPaths()
            credits = try await dependencies.liveRaceRepository.credits()
            resultIDs = Self.match(results: results, weekends: weekends)
            phase = .loaded
        } catch {
            phase = .failed
        }
    }

    func weekend(_ id: String) -> RaceWeekend? { weekends.first { $0.id == id } }

    func detail(for weekendID: String) -> RaceDetail? { details[weekendID] }

    func result(_ id: String) -> RaceResult? { results.first { $0.id == id } }

    func result(forWeekend id: String) -> RaceResult? { resultIDs[id].flatMap { result($0) } }

    func path(forImage name: String?) -> [CGPoint] {
        guard let name else { return [] }
        return circuitPaths[name.replacingOccurrences(of: "circuit-", with: "")] ?? []
    }

    /// The path on the upright picture of a circuit, which is called "hero-spa" for "circuit-spa".
    func heroPath(forImage name: String?) -> [CGPoint] {
        guard let name else { return [] }
        return heroPaths[name.replacingOccurrences(of: "circuit-", with: "")] ?? []
    }

    /// How far a circuit picture can move up under the page header before the track touches the text,
    /// which fills about the left half of the width.
    func headerOverlap(forImage name: String?, preferred: CGFloat) -> CGFloat {
        let pictureHeight: CGFloat = 315
        let halfTrack: CGFloat = 14
        guard let top = path(forImage: name).filter({ $0.x < 0.5 }).map(\.y).min() else { return preferred }
        return max(0, min(preferred, top * pictureHeight - halfTrack))
    }

    /// The empty space above and below the track in its picture that Today can close up, so the track sits
    /// under the date and the card starts just below it without covering it.
    func heroTrim(forImage name: String?) -> (top: CGFloat, bottom: CGFloat) {
        let pictureHeight: CGFloat = 315
        let ys = path(forImage: name).map(\.y)
        guard let top = ys.min(), let bottom = ys.max() else { return (0, 0) }
        // Above: the date, a gap and half a car. Below: the side of the track, its shadow and a gap.
        return (max(0, top * pictureHeight - 44), max(0, (1 - bottom) * pictureHeight - 34))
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
