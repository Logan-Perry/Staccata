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
    case race
    case qualifying
}

/// A single scheduled session (a race or a qualifying session).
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

    /// The short series name, plus "• Qualifying" for qualifying sessions.
    /// For example "Formula 1 • Qualifying" or "WEC".
    var subtitle: String {
        let series = SeriesDisplayNames.shortName(for: seriesID)
        switch kind {
        case .race: return series
        case .qualifying: return "\(series) • Qualifying"
        }
    }
}

/// The shape of the bundled schedule file.
nonisolated struct RaceScheduleFile: Codable, Sendable {
    let season: Int
    let timeZone: String
    let series: [RaceSeries]
    let events: [RaceSession]
}

/// Short display names for each series. Edit these to change how series are labeled in the app.
nonisolated enum SeriesDisplayNames {
    static let short: [String: String] = [
        "F1": "Formula 1",
        "WEC": "WEC",
        "IMSA": "IMSA",
        "INDYCAR": "IndyCar",
        "GTWC": "GTWC"
    ]

    static func shortName(for seriesID: String) -> String {
        short[seriesID] ?? seriesID
    }
}
