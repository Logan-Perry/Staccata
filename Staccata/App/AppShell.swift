//
//  AppShell.swift
//  Staccata
//

import CoreGraphics
import Foundation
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
    /// By the Monday before it.
    case weekend(Date)
    case profile
    case pro
    case info(InfoPage)
}

enum ResultsSection: Hashable {
    case races, standings
}

/// Which tab is selected, and where each tab is.
@Observable
final class AppShell {
    private(set) var tab: AppTab = .today
    var paths: [AppTab: [Route]] = [:]
    /// Whether the live bar sits beside the shrunken tab bar now, instead of on top of the full one.
    var isTabBarSmall = false

    var resultsSection: ResultsSection = .races
    var standingsSeries: Series = .f1
    /// Series that are turned off in Schedule only.
    var hiddenInSchedule: Set<Series> = []
    /// Goes up when the Schedule tab is tapped while it is already at its root.
    private(set) var scheduleResets = 0
    /// Goes up when the Search tab is tapped while it is already at its root, to start typing.
    private(set) var searchFocuses = 0

    /// Where the round profile button is on the screen.
    @ObservationIgnored var profileButton = CGRect.zero
    /// While it is, the profile button has no helmet yet.
    var isHelmetFlying = false
    /// Goes up when VoiceOver should go to the title of the page.
    var titleFocuses = 0

    var currentRoute: Route? { paths[tab]?.last }

    func select(_ newTab: AppTab) {
        if newTab == tab, newTab == .schedule, paths[newTab, default: []].isEmpty {
            scheduleResets += 1
        }
        if newTab == tab, newTab == .search, paths[newTab, default: []].isEmpty {
            searchFocuses += 1
        }
        tab = newTab
    }

    /// The track that was tapped to open a page, for every page that came from one.
    private var trackSources: [String: String] = [:]

    func trackSource(of route: Route, in tab: AppTab) -> String? { trackSources["\(tab)-\(route)"] }

    /// `track` is the key of the tapped picture, so the page can grow out of it.
    func push(_ route: Route, from track: String? = nil) {
        guard currentRoute != route else { return }
        trackSources["\(tab)-\(route)"] = track
        paths[tab, default: []].append(route)
    }

    /// From one live race to the other. The first one is replaced, so closing still goes back to where it was opened.
    func openLive(_ weekendID: String) {
        let route = Route.liveRace(weekendID: weekendID)
        if case .liveRace = currentRoute, currentRoute != route { paths[tab]?.removeLast() }
        push(route)
    }

    /// One page on top of a tab, whatever was open there before.
    func open(_ route: Route, in newTab: AppTab) {
        if paths[newTab] != [route] { paths[newTab] = [route] }
        tab = newTab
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
