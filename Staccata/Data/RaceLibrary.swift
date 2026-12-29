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
    /// How much of the loading is done, from 0 to 1.
    private(set) var progress = 0.0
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

    func load() async {
        phase = .loading
        progress = 0
        do {
            #if DEBUG
            for step in 1...10 where Opening.delay > 0 {
                try await Task.sleep(for: .seconds(Opening.delay / 10))
                progress = Double(step) / 20
            }
            #endif
            let season = try await Season.load(
                races: dependencies.raceRepository, details: dependencies.weekendRepository, results: dependencies.resultsRepository
            )
            progress = 0.5
            weekends = season.weekends
            details = season.details
            results = season.results
            standings = season.standings
            resultIDs = season.resultIDs
            news = try await dependencies.newsRepository.news()
            progress = 0.6
            search = try await dependencies.searchRepository.search()
            progress = 0.7
            liveRaces = try await dependencies.liveRaceRepository.liveRaces()
            progress = 0.8
            circuitPaths = try await dependencies.liveRaceRepository.circuitPaths()
            heroPaths = try await dependencies.liveRaceRepository.heroPaths()
            credits = try await dependencies.liveRaceRepository.credits()
            progress = 1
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
}
