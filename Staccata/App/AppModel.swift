//
//  AppModel.swift
//  Staccata
//

import Foundation
import Observation

/// The app's shared state, and the few rules that need more than one part of it.
@Observable
final class AppModel {
    let library: RaceLibrary
    let live = LiveStore()
    let shell = AppShell()
    let plan = Plan()
    let settings: AppSettings
    let privacy: ResultsPrivacy
    let reminders: Reminders
    let recentSearches: RecentSearches
    let drawnTracks: DrawnTracks

    init(dependencies: AppDependencies = .live, defaults: UserDefaults = .standard) {
        library = RaceLibrary(dependencies: dependencies)
        settings = AppSettings(defaults: defaults)
        privacy = ResultsPrivacy(defaults: defaults)
        reminders = Reminders(defaults: defaults)
        recentSearches = RecentSearches(defaults: defaults)
        drawnTracks = DrawnTracks(defaults: defaults)
    }

    var now: Date { library.now }

    func load() async {
        await library.load()
        guard library.phase == .loaded else { return }
        live.begin(library.liveRaces)
        await syncRaceStarts()
    }

    func syncRaceStarts() async {
        await reminders.syncRaceStarts(isOn: settings.raceStartAlerts, weekends: weekends)
    }

    // MARK: Followed content

    /// Weekends of followed series, by race start.
    var weekends: [RaceWeekend] { library.weekends.filter { settings.follows($0.series) } }

    var results: [RaceResult] { library.results.filter { settings.follows($0.series) } }

    var standings: [Standings] { library.standings.filter { settings.follows($0.series) } }

    /// Headlines of followed series. While results are hidden, stories that name a hidden winner are left out.
    var headlines: [Headline] {
        let all = (library.news?.headlines ?? []).filter { settings.follows($0.series) }
        let hidden = library.results.filter { privacy.hides($0.id) }
        return all.filter { headline in
            !hidden.contains { $0.series == headline.series && headline.title.contains($0.tileWinner) }
        }
    }

    // MARK: Live races

    func isLive(_ weekend: RaceWeekend) -> Bool {
        weekend.isRacing(at: now) && live.snapshot(weekend.id) != nil
    }

    /// Live races of followed series. Lap races come first, then the one that finishes first.
    var liveWeekends: [RaceWeekend] {
        weekends.filter(isLive).sorted { a, b in
            let aIsTimed = live.snapshot(a.id)?.isLaps == false
            let bIsTimed = live.snapshot(b.id)?.isLaps == false
            if aIsTimed != bIsTimed { return bIsTimed }
            return a.raceEnd < b.raceEnd
        }
    }

    /// Hidden on Today's root, on live races, in Search, and when nothing is live.
    var showsLiveBar: Bool {
        guard !liveWeekends.isEmpty, shell.tab != .search else { return false }
        switch shell.currentRoute {
        case .liveRace: return false
        case nil: return shell.tab != .today
        case .race, .result, .article: return true
        }
    }

    // MARK: Opening things

    /// The live race if it is on now, the result if there is one, otherwise the race page.
    func route(for weekend: RaceWeekend) -> Route {
        if isLive(weekend) { return .liveRace(weekendID: weekend.id) }
        if let result = library.result(forWeekend: weekend.id), weekend.raceEnd <= now { return .result(id: result.id) }
        return .race(weekendID: weekend.id)
    }

    func open(_ weekend: RaceWeekend, from track: String? = nil) { shell.push(route(for: weekend), from: track) }

    func open(_ destination: SearchDestination, image: String?, from track: String? = nil) {
        switch destination {
        case .weekend(let id):
            if let weekend = library.weekend(id) { open(weekend, from: track) } else { shell.showSchedule() }
        case .standings(let series):
            shell.showStandings(series)
        case .schedule:
            // A circuit with a race still to come opens that race instead.
            let next = library.weekends.first { $0.circuitImage != nil && $0.circuitImage == image && $0.raceEnd > now }
            if let next { open(next, from: track) } else { shell.showSchedule() }
        }
    }
}
