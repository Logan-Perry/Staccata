//
//  UserState.swift
//  Staccata
//

import Foundation
import Observation

/// The parts of Today that can be put in another order.
nonisolated enum HomeSection: String, CaseIterable, Identifiable, Sendable {
    case raceCards, whatMatters, byTheHour, comingUp, worthReading

    var id: String { rawValue }

    var title: String {
        switch self {
        case .raceCards: "Race cards"
        case .whatMatters: "What matters now"
        case .byTheHour: "Today by the hour"
        case .comingUp: "Coming up"
        case .worthReading: "Worth reading"
        }
    }

    /// Today is about the race cards, so those stay.
    var canBeRemoved: Bool { self != .raceCards }
}

nonisolated enum HelmetColor: String, CaseIterable, Codable, Identifiable, Sendable {
    case black, red, gold, green, blue, purple, white

    var id: String { rawValue }
}

/// The two colors of a helmet. The same color twice is a plain one.
nonisolated struct HelmetPaint: Codable, Equatable, Sendable {
    var body = HelmetColor.black
    var stripe = HelmetColor.red

    var summary: [String] { [body.rawValue, stripe.rawValue] }
}

/// What was chosen so far in the onboarding. Saved, so closing the app halfway loses nothing.
nonisolated struct OnboardingDraft: Codable, Equatable, Sendable {
    /// In the order they were picked, which becomes the person's order.
    var picked: [Series] = []
    /// `nil` while the helmet is still in primer.
    var body: HelmetColor?
    var stripe: HelmetColor?

    var followed: Set<Series> { Set(picked.isEmpty ? Series.allCases : picked) }
    var order: [Series] { picked + Series.allCases.filter { !picked.contains($0) } }

    /// Without a stripe the helmet is plain, and without any color it is our black and red one.
    var helmet: HelmetPaint { body.map { HelmetPaint(body: $0, stripe: stripe ?? $0) } ?? HelmetPaint() }
}

/// What the person has chosen in Settings.
@Observable
final class AppSettings {
    private let defaults: UserDefaults

    /// Stands in for a real profile.
    let name = "Logan"

    private(set) var followed: Set<Series> {
        didSet { defaults.set(followed.map(\.rawValue).sorted(), forKey: Key.followed) }
    }
    /// Every series, the most important one first. The ones that are switched off keep their place.
    var seriesOrder: [Series] { didSet { defaults.set(seriesOrder.map(\.rawValue), forKey: Key.seriesOrder) } }
    var raceStartAlerts: Bool { didSet { defaults.set(raceStartAlerts, forKey: Key.raceStarts) } }
    var addToCalendar: Bool { didSet { defaults.set(addToCalendar, forKey: Key.addToCalendar) } }

    /// The parts of Today, in the order the person chose. The ones that were removed are left out.
    var homeSections: [HomeSection] {
        didSet { defaults.set(homeSections.map(\.rawValue), forKey: Key.homeSections) }
    }

    /// The person's own color for every series.
    var palette: SeriesPalette { didSet { defaults.set(palette.changed, forKey: Key.seriesColors) } }

    /// The person's own helmet, instead of a picture.
    var helmet: HelmetPaint {
        didSet { defaults.set(try? JSONEncoder().encode(helmet), forKey: Key.helmet) }
    }
    /// The choices of the onboarding while it is not over.
    var draft: OnboardingDraft { didSet { defaults.set(try? JSONEncoder().encode(draft), forKey: Key.draft) } }
    /// Whether the onboarding is over.
    var hasStarted: Bool { didSet { defaults.set(hasStarted, forKey: Key.hasStarted) } }

    private enum Key {
        static let helmet = "settings.helmet"
        static let seriesColors = "settings.seriesColors"
        static let draft = "settings.onboarding"
        static let hasStarted = "settings.hasStarted"
        static let homeSections = "settings.homeSections"
        static let followed = "settings.followedSeries"
        static let seriesOrder = "settings.seriesOrder"
        static let raceStarts = "settings.raceStartAlerts"
        static let addToCalendar = "settings.addToCalendar"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let saved = defaults.stringArray(forKey: Key.followed)?.compactMap(Series.init(rawValue:)) ?? []
        followed = saved.isEmpty ? Set(Series.allCases) : Set(saved)
        seriesOrder = Series.order(from: defaults.stringArray(forKey: Key.seriesOrder) ?? [])
        raceStartAlerts = defaults.object(forKey: Key.raceStarts) as? Bool ?? true
        addToCalendar = defaults.object(forKey: Key.addToCalendar) as? Bool ?? false
        helmet = defaults.data(forKey: Key.helmet).flatMap { try? JSONDecoder().decode(HelmetPaint.self, from: $0) } ?? HelmetPaint()
        palette = SeriesPalette(changed: defaults.dictionary(forKey: Key.seriesColors) as? [String: String] ?? [:])
        draft = defaults.data(forKey: Key.draft).flatMap { try? JSONDecoder().decode(OnboardingDraft.self, from: $0) } ?? OnboardingDraft()
        hasStarted = defaults.bool(forKey: Key.hasStarted)
        let sections = defaults.stringArray(forKey: Key.homeSections)?.compactMap(HomeSection.init(rawValue:))
        homeSections = sections.map { $0.contains(.raceCards) ? $0 : [.raceCards] + $0 } ?? HomeSection.allCases
    }

    func follows(_ series: Series) -> Bool { followed.contains(series) }

    /// Everything at once, as the onboarding does.
    func follow(_ series: Set<Series>, order: [Series]) {
        followed = series
        seriesOrder = order
    }

    /// One place up is -1, and one place down is 1.
    func move(_ series: Series, by step: Int) {
        guard let index = seriesOrder.firstIndex(of: series), seriesOrder.indices.contains(index + step) else { return }
        seriesOrder.swapAt(index, index + step)
    }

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

    /// Reads what was saved outside the app.
    func reload() {
        let choice = defaults.object(forKey: Self.key) as? Bool
        let saved = Set(defaults.stringArray(forKey: Self.revealedKey) ?? [])
        if let choice, choice != isHiding { isHiding = choice }
        if hasChosen != (choice != nil) { hasChosen = choice != nil }
        if revealed != saved { revealed = saved }
    }

    /// Changes with everything that decides what is hidden.
    var summary: [String] { ["\(isHiding)"] + revealed.sorted() }

    func hides(_ id: String) -> Bool { isHiding && !revealed.contains(id) }

    /// Whether the order of races that are on now is hidden.
    var hidesLive: Bool { isHiding && hasChosen }

    func hidesLive(_ id: String) -> Bool { hidesLive && !revealed.contains(id) }

    func reveal(_ id: String) { revealed.insert(id) }
}

/// Whether the person has Staccata Pro. A stand-in until StoreKit is connected.
@Observable
final class Plan {
    private let defaults: UserDefaults
    private static let key = "settings.isPro"

    /// Everybody starts on the free plan.
    var isPro: Bool { didSet { defaults.set(isPro, forKey: Self.key) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isPro = defaults.bool(forKey: Self.key)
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
