//
//  SettingsTests.swift
//  StaccataTests
//

import Foundation
import Testing
@testable import Staccata

@MainActor
struct SettingsTests {
    private func defaults(_ name: String) throws -> UserDefaults {
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func helmetIsKept() throws {
        let defaults = try defaults("test.helmet")
        let settings = AppSettings(defaults: defaults)
        #expect(settings.helmet == HelmetPaint(body: .black, stripe: .red))
        settings.helmet.body = .white
        settings.helmet.stripe = .blue
        #expect(AppSettings(defaults: defaults).helmet == HelmetPaint(body: .white, stripe: .blue))
    }

    @Test func firstLaunchShowsOnce() throws {
        let defaults = try defaults("test.launch")
        let settings = AppSettings(defaults: defaults)
        #expect(!settings.hasStarted)
        settings.hasStarted = true
        #expect(AppSettings(defaults: defaults).hasStarted)
    }

    @Test func homeKeepsItsOrder() throws {
        let defaults = try defaults("test.home")
        let settings = AppSettings(defaults: defaults)
        #expect(settings.homeSections == HomeSection.allCases)
        settings.homeSections = [.comingUp, .raceCards]
        #expect(AppSettings(defaults: defaults).homeSections == [.comingUp, .raceCards])
        // The race cards can never go missing.
        defaults.set(["worthReading"], forKey: "settings.homeSections")
        #expect(AppSettings(defaults: defaults).homeSections == [.raceCards, .worthReading])
    }
}
