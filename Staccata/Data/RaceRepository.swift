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

/// Loads sessions from the JSON files bundled with the app and merges them.
nonisolated struct BundledJSONRaceRepository: RaceRepository {
    var resourceName = "staccata_races_2026"
    var extraResourceName = "sessions-to-add"

    func sessions(in interval: DateInterval) async throws -> [RaceSession] {
        let schedule: RaceScheduleFile = try BundledJSON.load(resourceName)
        let extra: ExtraSessionsFile = try BundledJSON.load(extraResourceName)
        let known = Set(schedule.events.map(\.id))
        return (schedule.events + extra.events.filter { !known.contains($0.id) })
            .filter { interval.contains($0.start) }
            .sorted { $0.start < $1.start }
    }
}

/// Reads and decodes a JSON file from the app bundle.
nonisolated enum BundledJSON {
    static func load<Value: Decodable>(_ name: String) throws -> Value {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
            throw RaceRepositoryError.missingResource(name)
        }
        return try makeDecoder().decode(Value.self, from: Data(contentsOf: url))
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
