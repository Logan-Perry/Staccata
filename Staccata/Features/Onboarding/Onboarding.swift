//
//  Onboarding.swift
//  Staccata
//

import Foundation
import Observation

/// The steps before the app opens for the first time, and how they follow each other.
@Observable
final class Onboarding {
    enum Step: Int, CaseIterable, Comparable {
        case welcome, series, helmet, stripe, reveal, alerts, pro, ready

        static func < (a: Step, b: Step) -> Bool { a.rawValue < b.rawValue }

        /// How many of the four bars at the top are full. Welcome and Ready have none.
        var bars: Int? {
            switch self {
            case .welcome, .ready: nil
            case .series: 1
            case .helmet: 2
            case .stripe, .reveal: 3
            case .alerts, .pro: 4
            }
        }

        /// Not on Alerts, where Not Now does the same.
        var hasSkip: Bool { [.series, .helmet, .stripe, .pro].contains(self) }

        /// The height of the panel on the design's screen.
        var panel: CGFloat {
            switch self {
            case .welcome, .alerts, .ready: 284
            case .series: 547
            // The reveal has no panel, only the room for its words.
            case .helmet, .stripe, .reveal: 330
            case .pro: 514
            }
        }
    }

    private(set) var step = Step.welcome
    /// When this step began. Everything that moves on it is worked out from here.
    private(set) var stepStart = Date.now
    /// The helmet is on its way to the profile button, over the real page.
    private(set) var isLanding = false
    /// While iOS shows its popup.
    @ObservationIgnored var isAsking = false
    /// Whether they are in the iOS settings to turn on alerts.
    @ObservationIgnored var waitsForSettings = false
    #if DEBUG
    /// Shows our own popup in place of the one from iOS.
    var asksPretend = false
    #endif
    /// The steps to go back to.
    @ObservationIgnored private var history: [Step] = []
    /// After Skip only Alerts is left, because nobody should miss that one.
    @ObservationIgnored private(set) var hasSkipped = false
    @ObservationIgnored let helmet = HelmetMotion()

    #if DEBUG
    init() {
        let start = UserDefaults.standard.integer(forKey: "onboardingStep")
        if start > 0, let step = Step(rawValue: start) { self.step = step }
    }

    /// Stops every step at one moment, to compare it with the design: `-onboardingStep 5 -onboardingTime 2`.
    static let frozenTime = UserDefaults.standard.object(forKey: "onboardingTime").map { _ in UserDefaults.standard.double(forKey: "onboardingTime") }
    #endif

    func time(at date: Date) -> Double {
        #if DEBUG
        if let frozen = Self.frozenTime { return frozen }
        #endif
        return max(0, date.timeIntervalSince(stepStart))
    }

    /// The step after this one.
    private var following: Step {
        if step == .alerts, hasSkipped { return .ready }
        return Step(rawValue: step.rawValue + 1) ?? .ready
    }

    func next() { go(to: following) }

    func skip() {
        if step < .alerts { hasSkipped = true }
        go(to: step < .alerts ? .alerts : .ready)
    }

    func back() {
        guard let last = history.popLast() else { return }
        hasSkipped = false
        change(to: last)
    }

    private func go(to new: Step) {
        guard new != step else { return }
        history.append(step)
        change(to: new)
    }

    private func change(to new: Step) {
        helmet.leave(step, time: time(at: .now))
        step = new
        stepStart = .now
    }

    /// The opening is over Welcome until then.
    func begin(at date: Date) {
        guard step == .welcome else { return }
        stepStart = date
    }

    /// Plays the step again from its beginning.
    func replay() {
        helmet.leave(step, time: time(at: .now))
        stepStart = .now
    }

    func land() {
        helmet.leave(step, time: time(at: .now))
        isLanding = true
        stepStart = .now
    }

    func finishLanding() { isLanding = false }
}

extension AppModel {
    /// The choices count from the moment Alerts comes, because that step and the ones after it show them.
    func applyDraft() {
        let draft = settings.draft
        settings.follow(draft.followed, order: draft.order)
        settings.helmet = draft.helmet
    }

    /// The first live race in the person's order, otherwise the next one. Also the first card on Today.
    var firstRace: RaceWeekend? { liveWeekends.first ?? weekends.first { $0.raceStart > now } }

    /// "Austria is live right now." or "Your first race is Mid-Ohio, next Sunday."
    var firstRaceSentence: String {
        guard let race = firstRace else { return "Your first race is on its way." }
        if isLive(race) { return "\(race.spokenName) is live right now." }
        let when = switch RaceTime.days(from: now, to: race.raceStart) {
        case ...0: " at \(RaceTime.time(race.raceStart))"
        case 1: ", tomorrow"
        case 2...6: ", on \(RaceTime.weekday(race.raceStart))"
        case 7: ", next \(RaceTime.weekday(race.raceStart))"
        default: ", on \(RaceTime.monthDay(race.raceStart))"
        }
        return "Your first race is \(race.spokenName)\(when)."
    }

    /// "Pro is on, free until July 5."
    var trialSentence: String? {
        plan.isPro ? "Pro is on, free until \(RaceTime.monthDay(RaceTime.adding(days: 7, to: now)))." : nil
    }
}
