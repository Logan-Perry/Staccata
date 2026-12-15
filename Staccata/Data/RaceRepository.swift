//
//  RaceRepository.swift
//  Staccata
//

import Foundation

/// A source of race sessions. Swap the implementation (for example to an API) without touching the UI.
nonisolated protocol RaceRepository: Sendable {
    /// Returns every session that starts within `interval`, sorted by start time.
    func sessions(in interval: DateInterval) async throws -> [RaceSession]
}

nonisolated enum RaceRepositoryError: Error {
    case missingResource(String)
}

/// Loads sessions from the JSON file bundled with the app.
nonisolated struct BundledJSONRaceRepository: RaceRepository {
    var resourceName = "staccata_races_2026"

    func sessions(in interval: DateInterval) async throws -> [RaceSession] {
        guard let url = Bundle.main.url(forResource: resourceName, withExtension: "json") else {
            throw RaceRepositoryError.missingResource(resourceName)
        }
        let data = try Data(contentsOf: url)
        let schedule = try Self.makeDecoder().decode(RaceScheduleFile.self, from: data)
        return schedule.events
            .filter { interval.contains($0.start) }
            .sorted { $0.start < $1.start }
    }

    /// Decodes `startET` strings like "2026-06-07T09:00:00-04:00".
    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let string = try container.decode(String.self)
            guard let date = ISO8601DateFormatter().date(from: string) else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "Invalid ISO 8601 date: \(string)"
                )
            }
            return date
        }
        return decoder
    }
}
