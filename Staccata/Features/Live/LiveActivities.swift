//
//  LiveActivities.swift
//  Staccata
//

import ActivityKit
import Foundation
import Observation
import WidgetKit

/// The switch in Profile, and everything behind it. Off until the person turns it on, and off again by itself.
///
/// It makes the state from what the app shows, so the lap on the Lock Screen is the lap in the app.
@Observable
final class LiveActivities {
    /// It turns itself off after this, so it can never be forgotten.
    nonisolated static let limit: TimeInterval = 60 * 60
    /// Without an update for this long after one was due, it no longer says that it is live.
    nonisolated static let patience: TimeInterval = 60

    private(set) var isOn: Bool { didSet { defaults.set(isOn, forKey: Self.key) } }
    /// Set when the switch went back because Live Activities are off in iOS Settings.
    var isRefused = false

    @ObservationIgnored weak var app: AppModel?
    private let defaults: UserDefaults
    private let sender: any ActivitySender
    /// A new activity may only appear right after the switch, or when a race comes back after there were none.
    /// Otherwise a missing one was swiped away.
    @ObservationIgnored private var mayStart = false
    @ObservationIgnored private var sent: RaceActivityAttributes.ContentState?
    @ObservationIgnored private var following: [Task<Void, Never>] = []
    /// One change at a time, so quick taps can never leave two activities.
    @ObservationIgnored private var lastChange: Task<Void, Never>?

    private static let key = "settings.liveActivitiesOn"

    init(defaults: UserDefaults, sender: any ActivitySender) {
        self.defaults = defaults
        self.sender = sender
        isOn = defaults.bool(forKey: Self.key)
        sender.onDismiss = { [weak self] in self?.turnOff() }
    }

    /// The loop begins when the switch goes on.
    private var turnedOnAt: Date { defaults.object(forKey: SampleLoop.startKey) as? Date ?? .distantPast }

    // MARK: The switch

    func turnOn() {
        guard !isOn, let app else { return }
        guard sender.isAllowed else {
            isRefused = true
            return
        }
        defaults.set(Date.now, forKey: SampleLoop.startKey)
        isOn = true
        mayStart = true
        app.restartClock()
        follow()
        WidgetCenter.shared.reloadAllTimelines()
    }

    func turnOff() {
        guard isOn else { return }
        isOn = false
        mayStart = false
        stopFollowing()
        app?.updateClock()
        apply()
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// At launch, and when the app comes back. Carries on with what is there, or clears up what is left over.
    func resume() {
        guard let app else { return }
        guard isOn else { return apply() }
        if Date.now.timeIntervalSince(turnedOnAt) >= Self.limit { return turnOff() }
        guard following.isEmpty else { return }
        mayStart = app.activityRaces.isEmpty
        app.updateClock()
        follow()
    }

    // MARK: While it is on

    private func follow() {
        stopFollowing()
        #if DEBUG
        SilentAudio.shared.start()
        #endif
        let left = turnedOnAt.addingTimeInterval(Self.limit).timeIntervalSinceNow
        let allowed = sender.allowedUpdates
        following = [
            // Every lap, a new phase, My series, its colors and hidden results.
            Task { [weak self, weak app] in
                let states = Observations { app.map { $0.plan.isPro ? $0.activityState : nil } ?? nil }
                for await state in states {
                    guard let self, !Task.isCancelled else { return }
                    if state == nil { turnOff() } else { apply() }
                }
            },
            Task { [weak self] in
                do { try await Task.sleep(for: .seconds(max(0, left))) } catch { return }
                self?.turnOff()
            },
            Task { [weak self] in
                for await isAllowed in allowed where !isAllowed { self?.turnOff() }
            }
        ]
        apply()
    }

    private func stopFollowing() {
        following.forEach { $0.cancel() }
        following = []
        #if DEBUG
        SilentAudio.shared.stop()
        #endif
    }

    private func apply() {
        let earlier = lastChange
        lastChange = Task {
            await earlier?.value
            await bringUpToDate()
        }
    }

    /// Brings the activity up to date and waits for it.
    func show() async {
        apply()
        await settle()
    }

    /// Waits until everything that was asked for has happened.
    func settle() async { await lastChange?.value }

    /// Looks at how things are now and not at what was asked, so only the last of many quick taps counts.
    private func bringUpToDate() async {
        guard isOn, let app, !app.activityRaces.isEmpty else {
            // With My series turned back on it may come back.
            mayStart = isOn
            sent = nil
            await sender.end()
            return
        }
        let state = app.activityState
        let staleDate = (app.live.nextChange ?? .now).addingTimeInterval(Self.patience)
        if sender.isShowing {
            mayStart = false
            guard state != sent else { return }
            let alert = alert(from: sent?.races, to: state.races)
            sent = state
            await sender.update(state, staleDate: staleDate, alert: alert)
        } else if mayStart {
            do {
                try sender.start(state, staleDate: staleDate)
                mayStart = false
                sent = state
            } catch {
                turnOff()
                isRefused = !sender.isAllowed
            }
        } else {
            turnOff()
        }
    }

    /// Only the safety car makes a sound, and only in the first loop.
    private func alert(from old: [ActivityRace]?, to new: [ActivityRace]) -> AlertConfiguration? {
        guard let app, app.live.moment.loop == 0, let race = new.first(where: \.isSafetyCar),
              let before = old?.first(where: { $0.id == race.id }), !before.isSafetyCar
        else { return nil }
        return AlertConfiguration(title: "Safety car", body: "\(race.name), \(race.spokenProgress)", sound: .default)
    }
}

// MARK: - The state

extension AppModel {
    var activityState: RaceActivityAttributes.ContentState {
        RaceActivityAttributes.ContentState(races: activityRaces, palette: settings.palette)
    }

    /// The races in the Live Activity, in the order of the live bar.
    var activityRaces: [ActivityRace] {
        liveWeekends.prefix(2).compactMap { weekend in
            live.snapshot(weekend.id).map { activityRace(weekend, $0) }
        }
    }

    private func activityRace(_ weekend: RaceWeekend, _ race: LiveSnapshot) -> ActivityRace {
        let moment = live.moment
        // Stricter than in the app, where a live race is only hidden once the person asked for it. Anyone can
        // look at a Lock Screen.
        let isHidden = privacy.hides(weekend.livePrivacyID)
        let phase: ActivityRace.Phase = switch moment.phase {
        // A race against the clock has been on for hours when the other one starts.
        case .countdown(let start): race.isLaps ? .countdown(until: start) : .racing
        case .racing: .racing
        case .finished: .finished
        }
        return ActivityRace(
            id: weekend.id, name: weekend.spokenName, title: weekend.title, series: weekend.series,
            circuitImage: weekend.circuitImage, phase: phase,
            lap: race.isLaps ? race.lap : nil, totalLaps: race.totalLaps, minutesLeft: race.minutesLeft,
            done: race.done, isSafetyCar: race.race.safetyCar != nil && moment.isSafetyCar, isHidden: isHidden,
            top: isHidden ? [] : race.cars.prefix(3).map { ActivityRace.Car(name: $0.name, gap: $0.gap) }
        )
    }

    /// "Show" on the Lock Screen. The app can have been started just for this.
    func showLiveOrder(of weekendID: String) async {
        if library.phase != .loaded { await load() }
        live.refresh()
        privacy.reload()
        privacy.reveal("live-\(weekendID)")
        activities.resume()
        await activities.show()
    }
}
