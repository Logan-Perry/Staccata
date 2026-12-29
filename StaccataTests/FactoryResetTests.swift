//
//  FactoryResetTests.swift
//  StaccataTests
//

import Foundation
import Testing
@testable import Staccata

private final class ResetIconChanger: IconChanger {
    let isSupported = true
    var name: String?
    func change(to name: String?) async throws { self.name = name }
}

/// Starting over has to leave an app that is no different from a new one.
@MainActor
struct FactoryResetTests {
    private let defaults: UserDefaults
    private let standard: UserDefaults
    private let icon = ResetIconChanger()
    private let suites = [UUID().uuidString, UUID().uuidString].map { "test.reset.\($0)" }

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suites[0]))
        standard = try #require(UserDefaults(suiteName: suites[1]))
    }

    private func makeApp(_ defaults: UserDefaults) -> AppModel {
        AppModel(defaults: defaults, activitySender: QuietActivitySender(), iconChanger: icon)
    }

    private func clearSuites() {
        for (place, name) in zip([defaults, standard], suites) { place.removePersistentDomain(forName: name) }
    }

    /// Changes everything a person can change.
    private func fill() -> AppModel {
        // These need permission or iOS, so they are filled where they are saved.
        for key in ["weekends", "calendar", "liveAlerts", "savedStories"] { defaults.set(["a"], forKey: "reminders.\(key)") }
        defaults.set(true, forKey: "settings.liveActivitiesOn")
        defaults.set(Date.now, forKey: SampleLoop.startKey)
        standard.set(150.0, forKey: "schedule.hourHeight")
        standard.set(true, forKey: "settings.hasStarted")

        let app = makeApp(defaults)
        app.settings.setFollowing(.f1, false)
        app.settings.seriesOrder.reverse()
        app.settings.raceStartAlerts.toggle()
        app.settings.addToCalendar.toggle()
        app.settings.homeSections = [.comingUp, .raceCards]
        app.settings.palette.set(SeriesSwatch.pink.color, for: .f1)
        app.settings.helmet = HelmetPaint(body: .white, stripe: .blue)
        app.settings.draft = OnboardingDraft(picked: [.f1], body: .red)
        app.settings.hasStarted = true
        app.plan.isPro = true
        app.privacy.isHiding = false
        app.privacy.showsHiddenNews = true
        app.privacy.reveal("a")
        app.recentSearches.add("Spa", sample: [])
        app.shell.select(.results)
        app.shell.push(.profile)
        app.shell.hiddenInSchedule = [.f1]
        return app
    }

    /// Everything that is stored in the parts of the app that remember something.
    private func values(of app: AppModel) -> [String: String] {
        let stores: [(String, Any)] = [
            ("settings", app.settings), ("plan", app.plan), ("privacy", app.privacy),
            ("reminders", app.reminders), ("search", app.recentSearches)
        ]
        var values: [String: String] = [:]
        for (name, store) in stores {
            for child in Mirror(reflecting: store).children {
                guard let label = child.label, !Self.isFixed(label) else { continue }
                values["\(name).\(label)"] = text(child.value)
            }
        }
        values["activities.isOn"] = "\(app.activities.isOn)"
        return values
    }

    /// Never changes while the app runs.
    private static func isFixed(_ label: String) -> Bool {
        ["defaults", "name", "deviceClock"].contains(label) || label.contains("observationRegistrar")
    }

    /// Sets have no order, so they are sorted.
    private func text(_ value: Any) -> String {
        let mirror = Mirror(reflecting: value)
        guard !mirror.children.isEmpty else { return "\(value)" }
        let parts = mirror.children.map { "\($0.label ?? ""):\(text($0.value))" }
        let isUnordered = mirror.displayStyle == .set || mirror.displayStyle == .dictionary
        return "[\((isUnordered ? parts.sorted() : parts).joined(separator: ","))]"
    }

    private func ourKeys(in place: UserDefaults, _ name: String) -> [String] {
        (place.persistentDomain(forName: name) ?? [:]).keys.sorted()
    }

    @Test func leavesNothingBehind() async throws {
        defer { clearSuites() }
        let new = values(of: makeApp(defaults))
        #expect(new.count > 12)
        let app = fill()
        icon.name = "helmet-white-blue"

        // A setting that was added, but not to `fill()`, is caught here.
        let filled = values(of: app)
        for key in new.keys.sorted() {
            #expect(filled[key] != new[key], "\(key) is not changed by fill(), so this test cannot tell whether it is reset")
        }

        await FactoryReset.erase(app, in: [defaults, standard])
        #expect(ourKeys(in: defaults, suites[0]) == [])
        #expect(ourKeys(in: standard, suites[1]) == [])
        #expect(icon.name == nil)

        let fresh = makeApp(defaults)
        #expect(values(of: fresh) == new)
        #expect(!fresh.settings.hasStarted)
        #expect(!fresh.plan.isPro)
        #expect(fresh.shell.tab == .today)
        #expect(fresh.shell.currentRoute == nil)
        #expect(fresh.shell.hiddenInSchedule.isEmpty)
    }

    @Test func worksThreeTimes() async {
        defer { clearSuites() }
        let new = values(of: makeApp(defaults))
        for _ in 0..<3 {
            await FactoryReset.erase(fill(), in: [defaults, standard])
            #expect(values(of: makeApp(defaults)) == new)
        }
    }

    /// Leaving Profile while it is replaced must not bring the painted helmet back as the icon.
    @Test func oldAppLeavesTheIconAlone() async {
        defer { clearSuites() }
        let app = fill()
        icon.name = "helmet-white-blue"
        app.icon.refresh()
        await FactoryReset.erase(app, in: [defaults, standard])
        app.icon.finishPainting(app.settings.helmet)
        await app.icon.settle()
        #expect(icon.name == nil)
    }

    /// Settings from before the App Group must not be copied over a second time.
    @Test func keepsTheMark() async throws {
        defer { clearSuites() }
        standard.set(true, forKey: "settings.hasStarted")
        AppGroup.moveSettings(from: standard, to: defaults)
        await FactoryReset.erase(makeApp(defaults), in: [defaults, standard])
        AppGroup.moveSettings(from: standard, to: defaults)
        #expect(ourKeys(in: defaults, suites[0]) == ["appGroup.hasMovedSettings"])
    }

    @Test func proIsSaved() {
        defer { clearSuites() }
        let plan = Plan(defaults: defaults)
        #expect(!plan.isPro)
        plan.isPro = true
        #expect(Plan(defaults: defaults).isPro)
    }
}
