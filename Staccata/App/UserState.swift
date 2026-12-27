//
//  UserState.swift
//  Staccata
//

import Foundation
import Observation

/// What the person has chosen in Settings.
@Observable
final class AppSettings {
    private let defaults: UserDefaults

    /// Stands in for a real profile.
    let name = "Logan"
    var initial: String { String(name.prefix(1)) }

    private(set) var followed: Set<Series> {
        didSet { defaults.set(followed.map(\.rawValue).sorted(), forKey: Key.followed) }
    }
    var raceStartAlerts: Bool { didSet { defaults.set(raceStartAlerts, forKey: Key.raceStarts) } }
    var liveActivities: Bool { didSet { defaults.set(liveActivities, forKey: Key.liveActivities) } }
    var addToCalendar: Bool { didSet { defaults.set(addToCalendar, forKey: Key.addToCalendar) } }

    private enum Key {
        static let followed = "settings.followedSeries"
        static let raceStarts = "settings.raceStartAlerts"
        static let liveActivities = "settings.liveActivities"
        static let addToCalendar = "settings.addToCalendar"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.stringArray(forKey: Key.followed)?.compactMap(Series.init(rawValue:)) ?? []
        followed = saved.isEmpty ? Set(Series.allCases) : Set(saved)
        raceStartAlerts = defaults.object(forKey: Key.raceStarts) as? Bool ?? true
        liveActivities = defaults.object(forKey: Key.liveActivities) as? Bool ?? true
        addToCalendar = defaults.object(forKey: Key.addToCalendar) as? Bool ?? false
    }

    func follows(_ series: Series) -> Bool { followed.contains(series) }

    /// The last followed series cannot be turned off.
    func canTurnOff(_ series: Series) -> Bool { followed != [series] }

    func setFollowing(_ series: Series, _ isOn: Bool) {
        if isOn {
            followed.insert(series)
        } else if canTurnOff(series) {
            followed.remove(series)
        }
    }
}

/// Keeps results out of sight for people who have not watched yet.
///
/// Finished races start out hidden. Live races are only hidden once the person has asked for it,
/// because opening one usually means wanting to see it.
@Observable
final class ResultsPrivacy {
    private let defaults: UserDefaults
    private static let key = "results.hidden"
    private static let revealedKey = "results.revealed"

    var isHiding: Bool {
        didSet {
            defaults.set(isHiding, forKey: Self.key)
            hasChosen = true
            if isHiding {
                revealed = []
                showsHiddenNews = false
            }
        }
    }
    /// Whether News shows the stories that give away a result. Not saved, and the results stay hidden.
    var showsHiddenNews = false
    private var hasChosen: Bool
    /// Results shown one by one. Saved, so each race is only revealed once.
    private var revealed: Set<String> {
        didSet { defaults.set(revealed.sorted(), forKey: Self.revealedKey) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let choice = defaults.object(forKey: Self.key) as? Bool
        isHiding = choice ?? true
        hasChosen = choice != nil
        revealed = Set(defaults.stringArray(forKey: Self.revealedKey) ?? [])
    }

    func hides(_ id: String) -> Bool { isHiding && !revealed.contains(id) }

    /// Whether the order of races that are on now is hidden.
    var hidesLive: Bool { isHiding && hasChosen }

    func hidesLive(_ id: String) -> Bool { hidesLive && !revealed.contains(id) }

    func reveal(_ id: String) { revealed.insert(id) }
}

/// Whether the person has Staccata Pro. A stand-in until StoreKit is connected.
@Observable
final class Plan {
    /// Starts as `true` so the demo shows live timing.
    var isPro = true
}

/// Races whose track has been drawn once. After that the page opens without it.
@Observable
final class DrawnTracks {
    private let defaults: UserDefaults
    private static let key = "tracks.drawn"
    private var ids: Set<String>

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        ids = Set(defaults.stringArray(forKey: Self.key) ?? [])
    }

    func contains(_ weekendID: String) -> Bool { ids.contains(weekendID) }

    func insert(_ weekendID: String) {
        ids.insert(weekendID)
        defaults.set(ids.sorted(), forKey: Self.key)
    }
}

/// Recent searches, newest first.
@Observable
final class RecentSearches {
    private let defaults: UserDefaults
    private static let key = "search.recent"
    private var saved: [String]?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        saved = defaults.stringArray(forKey: Self.key)
    }

    /// Up to three searches. Starts with the samples.
    func terms(sample: [String]) -> [String] { Array((saved ?? sample).prefix(3)) }

    func add(_ term: String, sample: [String]) {
        let term = term.trimmingCharacters(in: .whitespaces)
        guard !term.isEmpty else { return }
        let others = terms(sample: sample).filter { $0.caseInsensitiveCompare(term) != .orderedSame }
        let updated = Array(([term] + others).prefix(3))
        saved = updated
        defaults.set(updated, forKey: Self.key)
    }
}
