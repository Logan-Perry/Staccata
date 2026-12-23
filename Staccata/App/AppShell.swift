//
//  AppShell.swift
//  Staccata
//

import Observation

enum AppTab: Hashable, CaseIterable {
    case today, schedule, results, news, search
}

/// Everything that can be pushed inside a tab.
nonisolated enum Route: Hashable, Sendable {
    case liveRace(weekendID: String)
    case race(weekendID: String)
    case result(id: String)
    case article(id: String)
}

enum ResultsSection: Hashable {
    case races, standings
}

/// Which tab is selected, and where each tab is.
@Observable
final class AppShell {
    private(set) var tab: AppTab = .today
    var paths: [AppTab: [Route]] = [:]
    var showsSettings = false
    var showsPro = false

    var resultsSection: ResultsSection = .races
    var standingsSeries: Series = .f1
    /// Goes up when the Schedule tab is tapped while it is already at its root.
    private(set) var scheduleResets = 0

    var currentRoute: Route? { paths[tab]?.last }

    func select(_ newTab: AppTab) {
        if newTab == tab, newTab == .schedule, paths[newTab, default: []].isEmpty {
            scheduleResets += 1
        }
        tab = newTab
    }

    func push(_ route: Route) {
        guard currentRoute != route else { return }
        paths[tab, default: []].append(route)
    }

    func showStandings(_ series: Series) {
        standingsSeries = series
        resultsSection = .standings
        paths[.results] = []
        tab = .results
    }

    func showRaces() {
        resultsSection = .races
        paths[.results] = []
        tab = .results
    }

    func showSchedule() {
        paths[.schedule] = []
        tab = .schedule
    }
}
