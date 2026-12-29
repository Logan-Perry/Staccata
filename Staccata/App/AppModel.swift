//
//  AppModel.swift
//  Staccata
//

import Foundation
import Observation

/// The app's shared state, and the few rules that need more than one part of it.
@Observable
final class AppModel {
    /// The app itself, which can also be started without a screen, by a button on the Lock Screen.
    #if DEBUG
    /// Replaced by a new one when a test starts over.
    static var shared = OnboardingTour.makeApp()
    #else
    static let shared = AppModel()
    #endif

    let library: RaceLibrary
    let live: LiveStore
    let shell = AppShell()
    let plan: Plan
    let settings: AppSettings
    let privacy: ResultsPrivacy
    let reminders: Reminders
    let recentSearches: RecentSearches
    let activities: LiveActivities
    let icon: AppIcon

    /// The live races only move on while somebody can see them: in the app, or in the Live Activity.
    var isInBackground = true { didSet { updateClock() } }
    @ObservationIgnored private var clock: Task<Void, Never>?
    /// A link that came in before the races were loaded.
    @ObservationIgnored private var waitingLink: URL?

    init(
        dependencies: AppDependencies = .live, defaults: UserDefaults = AppGroup.appDefaults,
        activitySender: any ActivitySender = LocalActivitySender(), iconChanger: any IconChanger = SystemIconChanger()
    ) {
        live = LiveStore(clock: dependencies.dateProvider)
        library = RaceLibrary(dependencies: dependencies)
        settings = AppSettings(defaults: defaults)
        plan = Plan(defaults: defaults)
        privacy = ResultsPrivacy(defaults: defaults)
        reminders = Reminders(defaults: defaults)
        recentSearches = RecentSearches(defaults: defaults)
        activities = LiveActivities(defaults: defaults, sender: activitySender)
        icon = AppIcon(changer: iconChanger)
        activities.app = self
    }

    /// Moves along with the live races, so everything on screen agrees.
    var now: Date { live.moment.now }

    func load() async {
        await loadLibrary()
        await startWork()
    }

    /// Only what the screens need.
    func loadLibrary() async {
        await library.load()
        guard library.phase == .loaded else { return }
        live.begin(library.liveRaces)
        if let link = waitingLink {
            waitingLink = nil
            open(link)
        }
    }

    /// What can wait until the opening is over.
    func startWork() async {
        guard library.phase == .loaded else { return }
        activities.resume()
        await syncRaceStarts()
    }

    // MARK: The clock

    func updateClock() {
        guard !isInBackground || activities.isOn else {
            clock?.cancel()
            clock = nil
            return
        }
        if clock == nil { clock = Task { [live] in await live.run() } }
    }

    /// For when the loop has a new beginning.
    func restartClock() {
        clock?.cancel()
        clock = nil
        live.refresh()
        updateClock()
    }

    /// Nobody gets alerts before the first launch is over.
    func syncRaceStarts() async {
        await reminders.syncRaceStarts(isOn: settings.raceStartAlerts && settings.hasStarted, weekends: weekends)
    }

    // MARK: Followed content

    /// Weekends of followed series, by race start.
    var weekends: [RaceWeekend] {
        library.weekends.filter { settings.follows($0.series) }.byStart(order: settings.seriesOrder)
    }

    var results: [RaceResult] { library.results.filter { settings.follows($0.series) } }

    var standings: [Standings] { library.standings.filter { settings.follows($0.series) } }

    private var followedHeadlines: [Headline] {
        (library.news?.headlines ?? []).filter { settings.follows($0.series) }
    }

    private func givesAwayHiddenResult(_ headline: Headline) -> Bool {
        headline.givesAway.map(privacy.hides) ?? false
    }

    /// Headlines of followed series, without the ones that give away a hidden result.
    var headlines: [Headline] { followedHeadlines.filter { !givesAwayHiddenResult($0) } }

    /// The ones that were left out.
    var hiddenHeadlines: [Headline] { followedHeadlines.filter(givesAwayHiddenResult) }

    /// What News lists. With "Show" it also has the hidden ones, in their usual place.
    var newsHeadlines: [Headline] { privacy.showsHiddenNews ? followedHeadlines : headlines }

    // MARK: Live races

    func isLive(_ weekend: RaceWeekend) -> Bool {
        weekend.isRacing(at: now) && live.snapshot(weekend.id) != nil
    }

    /// Live races of followed series, in the person's order.
    var liveWeekends: [RaceWeekend] { weekends.live(in: library.liveRaces, at: now, order: settings.seriesOrder) }

    /// Whether the first page of each tab has the live bar, for as long as a race is live.
    var showsLiveBar: Bool { !liveWeekends.isEmpty }

    /// The live bar belongs to the tab bar, so opened pages have neither.
    var isLiveBarVisible: Bool { showsLiveBar && shell.currentRoute == nil }

    // MARK: Opening things

    /// The live race if it is on now, the result if there is one, otherwise the race page.
    func route(for weekend: RaceWeekend) -> Route {
        if isLive(weekend) { return .liveRace(weekendID: weekend.id) }
        if let result = library.result(forWeekend: weekend.id), weekend.raceEnd <= now { return .result(id: result.id) }
        return .race(weekendID: weekend.id)
    }

    /// From the Live Activity or a widget. A widget opens a page in the tab it belongs to, so Back goes there.
    func open(_ link: URL) {
        guard library.phase == .loaded else {
            waitingLink = link
            return
        }
        switch AppLink(link) {
        case .live(let id):
            guard let weekend = library.weekend(id) else { return }
            if isLive(weekend) { shell.openLive(id) } else { open(weekend) }
        case .race(let id):
            if let weekend = library.weekend(id) { shell.open(route(for: weekend), in: .today) }
        case .weekend(let monday): shell.open(.weekend(monday), in: .schedule)
        case .result(let id): shell.open(.result(id: id), in: .results)
        case .standings(let series): shell.showStandings(series)
        case .profile: shell.open(.profile, in: .today)
        case nil: break
        }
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
