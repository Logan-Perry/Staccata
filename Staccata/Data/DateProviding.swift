//
//  DateProviding.swift
//  Staccata
//

import Foundation

/// Supplies "now" so screens never call `Date()` directly and can run against a fixed date.
nonisolated protocol DateProviding: Sendable {
    var now: Date { get }
}

/// Pins "now" to a fixed moment. Defaults to Sunday, June 7, 2026 at 12:00 PM Eastern.
nonisolated struct FixedDateProvider: DateProviding {
    /// June 7, 2026, 12:00 PM EDT (16:00 UTC).
    static let defaultDate: Date = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .eastern
        let components = DateComponents(year: 2026, month: 6, day: 7, hour: 12)
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 1_780_848_000)
    }()

    let now: Date

    init(now: Date = FixedDateProvider.defaultDate) {
        self.now = now
    }
}

/// The real device clock.
nonisolated struct SystemDateProvider: DateProviding {
    var now: Date { Date() }
}

extension TimeZone {
    /// All race times are stored and shown in US Eastern time.
    nonisolated static let eastern = TimeZone(identifier: "America/New_York") ?? .current
}
