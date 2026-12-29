//
//  Reminders.swift
//  Staccata
//

import Foundation
import Observation
import UserNotifications

/// Reminders, calendar entries, live race alerts and saved stories.
@Observable
final class Reminders {
    private let defaults: UserDefaults
    /// The real clock. Notifications can only be scheduled against real time.
    private let deviceClock: any DateProviding

    private(set) var weekends: Set<String> { didSet { save(weekends, Key.weekends) } }
    private(set) var calendar: Set<String> { didSet { save(calendar, Key.calendar) } }
    private(set) var liveAlerts: Set<String> { didSet { save(liveAlerts, Key.liveAlerts) } }
    private(set) var savedStories: Set<String> { didSet { save(savedStories, Key.stories) } }

    private enum Key {
        static let weekends = "reminders.weekends"
        static let calendar = "reminders.calendar"
        static let liveAlerts = "reminders.liveAlerts"
        static let stories = "reminders.savedStories"
    }

    init(defaults: UserDefaults = .standard, deviceClock: any DateProviding = SystemDateProvider()) {
        self.defaults = defaults
        self.deviceClock = deviceClock
        weekends = Set(defaults.stringArray(forKey: Key.weekends) ?? [])
        calendar = Set(defaults.stringArray(forKey: Key.calendar) ?? [])
        liveAlerts = Set(defaults.stringArray(forKey: Key.liveAlerts) ?? [])
        savedStories = Set(defaults.stringArray(forKey: Key.stories) ?? [])
    }

    private func save(_ values: Set<String>, _ key: String) {
        defaults.set(values.sorted(), forKey: key)
    }

    /// Without asking.
    func permission() async -> UNAuthorizationStatus { await UNUserNotificationCenter.current().notificationSettings().authorizationStatus }

    /// Asks the first time. Returns `false` when notifications are not allowed.
    func requestPermission() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    // MARK: Race reminders

    /// Returns `false` when notifications are refused, and leaves the reminder off.
    func setReminder(for weekend: RaceWeekend) async -> Bool {
        guard await requestPermission() else { return false }
        weekends.insert(weekend.id)
        await schedule(weekend, prefix: "race")
        return true
    }

    func removeReminder(for weekend: RaceWeekend) {
        weekends.remove(weekend.id)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["race-\(weekend.id)"])
    }

    /// The Race Starts setting: one reminder for every followed race that is still to come.
    /// Races with their own reminder are skipped so nobody is told twice.
    func syncRaceStarts(isOn: Bool, weekends races: [RaceWeekend]) async {
        let center = UNUserNotificationCenter.current()
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("start-") }
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard isOn, await center.notificationSettings().authorizationStatus == .authorized else { return }
        for weekend in races where !weekends.contains(weekend.id) {
            await schedule(weekend, prefix: "start")
        }
    }

    private func schedule(_ weekend: RaceWeekend, prefix: String) async {
        let fireDate = weekend.raceStart.addingTimeInterval(-15 * 60)
        // The demo clock can be in the past. Then the reminder is only remembered.
        guard fireDate > deviceClock.now else { return }
        let content = UNMutableNotificationContent()
        content.title = weekend.title
        content.body = "Starts in 15 minutes"
        content.sound = .default
        let parts = RaceTime.calendar.dateComponents([.calendar, .timeZone, .year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
        try? await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "\(prefix)-\(weekend.id)", content: content, trigger: trigger)
        )
    }

    // MARK: Calendar, alerts and stories

    func markInCalendar(_ weekendID: String) { calendar.insert(weekendID) }

    func toggleLiveAlerts(_ weekendID: String) { liveAlerts.formSymmetricDifference([weekendID]) }

    func toggleStory(_ articleID: String) { savedStories.formSymmetricDifference([articleID]) }
}
