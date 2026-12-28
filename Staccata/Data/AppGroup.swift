//
//  AppGroup.swift
//  Staccata
//

import Foundation

/// What the app and its widgets share.
nonisolated enum AppGroup {
    static let id = "group.Staccata.StaccataMotorsport"

    static let defaults = UserDefaults(suiteName: id) ?? .standard

    /// For the app only. Settings from before the App Group come along the first time.
    static let appDefaults: UserDefaults = {
        moveSettings(from: .standard, to: defaults)
        return defaults
    }()

    private static let movedKey = "appGroup.hasMovedSettings"
    private static let prefixes = ["settings.", "results.", "reminders.", "search."]

    /// Copies once, and leaves the old values where they are.
    static func moveSettings(from old: UserDefaults, to new: UserDefaults) {
        guard old != new, !new.bool(forKey: movedKey) else { return }
        for (key, value) in old.dictionaryRepresentation() where prefixes.contains(where: key.hasPrefix) {
            if new.object(forKey: key) == nil { new.set(value, forKey: key) }
        }
        new.set(true, forKey: movedKey)
    }
}
