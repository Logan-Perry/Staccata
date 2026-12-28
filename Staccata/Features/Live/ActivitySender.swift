//
//  ActivitySender.swift
//  Staccata
//

import ActivityKit
import Foundation

/// Brings a finished state to the Lock Screen. Kept apart from `LiveActivities`, which decides what to show and
/// when, so that a server can take over the sending later.
protocol ActivitySender: AnyObject {
    /// Whether iOS lets the app show Live Activities.
    var isAllowed: Bool { get }
    var allowedUpdates: AsyncStream<Bool> { get }
    var isShowing: Bool { get }
    /// Called when the person swipes the activity away.
    var onDismiss: () -> Void { get set }

    func start(_ state: RaceActivityAttributes.ContentState, staleDate: Date) throws
    func update(_ state: RaceActivityAttributes.ContentState, staleDate: Date, alert: AlertConfiguration?) async
    /// Removes every activity of ours at once.
    func end() async
}

/// Shows the activity from this phone.
final class LocalActivitySender: ActivitySender {
    private typealias RaceActivity = Activity<RaceActivityAttributes>

    private let info = ActivityAuthorizationInfo()
    private var watching: (id: String, task: Task<Void, Never>)?
    var onDismiss: () -> Void = {}

    var isAllowed: Bool { info.areActivitiesEnabled }

    var allowedUpdates: AsyncStream<Bool> {
        let updates = info.activityEnablementUpdates
        return AsyncStream { stream in
            let task = Task {
                for await isAllowed in updates { stream.yield(isAllowed) }
                stream.finish()
            }
            stream.onTermination = { _ in task.cancel() }
        }
    }

    private var current: [RaceActivity] {
        RaceActivity.activities.filter { $0.activityState == .active || $0.activityState == .stale }
    }

    var isShowing: Bool { !current.isEmpty }

    func start(_ state: RaceActivityAttributes.ContentState, staleDate: Date) throws {
        watch(try RaceActivity.request(
            attributes: RaceActivityAttributes(), content: ActivityContent(state: state, staleDate: staleDate)
        ))
    }

    func update(_ state: RaceActivityAttributes.ContentState, staleDate: Date, alert: AlertConfiguration?) async {
        guard let first = current.first else { return }
        watch(first)
        for extra in current.dropFirst() { await extra.end(nil, dismissalPolicy: .immediate) }
        await first.update(ActivityContent(state: state, staleDate: staleDate), alertConfiguration: alert)
    }

    func end() async {
        watching?.task.cancel()
        watching = nil
        for activity in RaceActivity.activities { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    private func watch(_ activity: RaceActivity) {
        guard watching?.id != activity.id else { return }
        watching?.task.cancel()
        let id = activity.id
        watching = (id, Task { [weak self] in
            for await state in activity.activityStateUpdates where state == .dismissed || state == .ended {
                guard let self, !Task.isCancelled, watching?.id == id else { return }
                watching = nil
                onDismiss()
                return
            }
        })
    }
}

/// Shows nothing. For previews, which must not leave anything on a Lock Screen.
final class QuietActivitySender: ActivitySender {
    let isAllowed = true
    let isShowing = false
    var onDismiss: () -> Void = {}
    var allowedUpdates: AsyncStream<Bool> { AsyncStream { $0.finish() } }

    func start(_ state: RaceActivityAttributes.ContentState, staleDate: Date) throws {}
    func update(_ state: RaceActivityAttributes.ContentState, staleDate: Date, alert: AlertConfiguration?) async {}
    func end() async {}
}
