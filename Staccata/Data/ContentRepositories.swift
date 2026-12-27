//
//  ContentRepositories.swift
//  Staccata
//

import CoreGraphics
import Foundation

/// Race weekends with their display details and race page extras.
nonisolated protocol WeekendRepository: Sendable {
    func weekendDetails() async throws -> [WeekendDetail]
    func raceDetails() async throws -> [RaceDetail]
}

/// Live timing, plus the paths the cars drive.
nonisolated protocol LiveRaceRepository: Sendable {
    func liveRaces() async throws -> [LiveRace]
    func circuitPaths() async throws -> [String: [CGPoint]]
    /// The same for the upright pictures on Today.
    func heroPaths() async throws -> [String: [CGPoint]]
    /// The credits that have to be shown with the circuit pictures.
    func credits() async throws -> Credits
}

nonisolated protocol ResultsRepository: Sendable {
    func results() async throws -> [RaceResult]
    func standings() async throws -> [Standings]
}

nonisolated protocol NewsRepository: Sendable {
    func news() async throws -> NewsFile
}

nonisolated protocol SearchRepository: Sendable {
    func search() async throws -> SearchFile
}

// MARK: - Bundled samples

nonisolated struct BundledJSONWeekendRepository: WeekendRepository {
    func weekendDetails() async throws -> [WeekendDetail] {
        let file: WeekendsFile = try BundledJSON.load("weekends")
        return file.weekends
    }

    func raceDetails() async throws -> [RaceDetail] {
        let file: RaceDetailsFile = try BundledJSON.load("race-details")
        return file.details
    }
}

nonisolated struct BundledJSONLiveRaceRepository: LiveRaceRepository {
    func liveRaces() async throws -> [LiveRace] {
        let file: LiveFile = try BundledJSON.load("live")
        return file.races
    }

    func circuitPaths() async throws -> [String: [CGPoint]] {
        let file: CircuitPathsFile = try BundledJSON.load("circuit-paths")
        return file.circuits
    }

    func heroPaths() async throws -> [String: [CGPoint]] {
        let file: CircuitPathsFile = try BundledJSON.load("hero-paths")
        return file.circuits
    }

    func credits() async throws -> Credits {
        guard let url = Bundle.main.url(forResource: "LICENSE-circuits", withExtension: "txt") else {
            throw RaceRepositoryError.missingResource("LICENSE-circuits")
        }
        return Credits(text: try String(contentsOf: url, encoding: .utf8))
    }
}

nonisolated struct BundledJSONResultsRepository: ResultsRepository {
    func results() async throws -> [RaceResult] {
        let file: ResultsFile = try BundledJSON.load("results")
        return file.results
    }

    func standings() async throws -> [Standings] {
        let file: StandingsFile = try BundledJSON.load("standings")
        return file.standings
    }
}

nonisolated struct BundledJSONNewsRepository: NewsRepository {
    func news() async throws -> NewsFile { try BundledJSON.load("news") }
}

nonisolated struct BundledJSONSearchRepository: SearchRepository {
    func search() async throws -> SearchFile { try BundledJSON.load("search") }
}

/// Always fails, for previewing the error state.
nonisolated struct FailingNewsRepository: NewsRepository {
    func news() async throws -> NewsFile { throw RaceRepositoryError.missingResource("news") }
}
