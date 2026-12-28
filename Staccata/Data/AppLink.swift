//
//  AppLink.swift
//  Staccata
//

import Foundation

/// Where a tap on the Live Activity or a widget leads.
nonisolated enum AppLink: Equatable, Sendable {
    /// A live race, on top of what is open.
    case live(String)
    case race(String)
    /// By the Monday before it.
    case weekend(Date)
    case result(String)
    case standings(Series)
    case profile

    private static let scheme = "staccata"

    private var parts: (String, String) {
        switch self {
        case .live(let id): ("live", id)
        case .race(let id): ("race", id)
        case .weekend(let monday): ("weekend", RaceTime.dayText(monday))
        case .result(let id): ("result", id)
        case .standings(let series): ("standings", series.rawValue)
        case .profile: ("profile", "")
        }
    }

    var url: URL? { URL(string: "\(Self.scheme)://\(parts.0)/\(parts.1)") }

    init?(_ url: URL) {
        guard url.scheme == Self.scheme else { return nil }
        let value = url.lastPathComponent
        switch url.host() {
        case "live": self = .live(value)
        case "race": self = .race(value)
        case "weekend":
            guard let day = RaceTime.day(from: value) else { return nil }
            self = .weekend(day)
        case "result": self = .result(value)
        case "standings":
            guard let series = Series(rawValue: value) else { return nil }
            self = .standings(series)
        case "profile": self = .profile
        default: return nil
        }
    }
}
