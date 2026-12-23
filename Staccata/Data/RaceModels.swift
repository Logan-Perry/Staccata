//
//  RaceModels.swift
//  Staccata
//

import Foundation

/// A racing series, such as Formula 1 or WEC.
nonisolated struct RaceSeries: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let name: String
}

/// The kind of on-track session.
nonisolated enum SessionKind: String, Codable, Hashable, Sendable {
    case practice
    case practice1
    case practice2
    case sprintQualifying
    case sprint
    case qualifying
    case race

    var label: String {
        switch self {
        case .practice: "Practice"
        case .practice1: "Practice 1"
        case .practice2: "Practice 2"
        case .sprintQualifying: "Sprint qualifying"
        case .sprint: "Sprint"
        case .qualifying: "Qualifying"
        case .race: "Race"
        }
    }
}

/// A single scheduled session, from practice to the race.
nonisolated struct RaceSession: Codable, Hashable, Identifiable, Sendable {
    let id: String
    let weekendId: String
    /// The series ID, for example "F1" or "INDYCAR".
    let seriesID: String
    let name: String
    let kind: SessionKind
    let start: Date
    /// `false` when the date is right but the time is still an estimate.
    let timeConfirmed: Bool
    /// The track outline asset. `nil` until tracks are added.
    let trackId: String?

    enum CodingKeys: String, CodingKey {
        case id, weekendId, name, timeConfirmed, trackId
        case seriesID = "series"
        case kind = "session"
        case start = "startET"
    }

    var series: Series? { Series(rawValue: seriesID) }
}

/// The shape of the bundled schedule file.
nonisolated struct RaceScheduleFile: Codable, Sendable {
    let season: Int
    let timeZone: String
    let series: [RaceSeries]
    let events: [RaceSession]
}

/// The shape of the file with extra practice and sprint sessions.
nonisolated struct ExtraSessionsFile: Codable, Sendable {
    let events: [RaceSession]
}

/// Short display names for each series. Edit these to change how series are labeled in the app.
nonisolated enum SeriesDisplayNames {
    static let short: [String: String] = [
        "F1": "Formula 1",
        "WEC": "WEC",
        "IMSA": "IMSA",
        "INDYCAR": "IndyCar",
        "GTWC": "GT World Challenge"
    ]

    static func shortName(for seriesID: String) -> String {
        short[seriesID] ?? seriesID
    }
}
