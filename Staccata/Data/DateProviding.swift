//
//  DateProviding.swift
//  Staccata
//

import Foundation

/// Supplies "now" so screens never call `Date()` directly and can run against a fixed date.
nonisolated protocol DateProviding: Sendable {
    var now: Date { get }
    /// Where the sample races are at a real moment.
    func moment(at date: Date) -> SampleLoop.Moment
    /// The real moment at which `moment(at:)` changes next. `nil` when it never does.
    func nextChange(after date: Date) -> Date?
}

extension DateProviding {
    /// Without a loop the sample stays where it begins.
    nonisolated func moment(at date: Date) -> SampleLoop.Moment {
        SampleLoop.Moment(phase: .racing, lap: 0, lapsDone: 0, now: now, isSafetyCar: false, loop: 0)
    }

    nonisolated func nextChange(after date: Date) -> Date? { nil }
}

/// Pins "now" to a fixed moment. Defaults to Sunday, June 28, 2026 at 9:41 AM Eastern.
nonisolated struct FixedDateProvider: DateProviding {
    /// June 28, 2026, 9:41 AM EDT (13:41 UTC). A race day with two live races.
    static let defaultDate = date(month: 6, day: 28, hour: 9, minute: 41)

    /// June 30, 2026, 9:41 AM EDT. A day without races, for previews.
    static let quietDate = date(month: 6, day: 30, hour: 9, minute: 41)

    private static func date(month: Int, day: Int, hour: Int, minute: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .eastern
        let components = DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
        return calendar.date(from: components) ?? Date(timeIntervalSince1970: 1_782_654_060)
    }

    let now: Date

    init(now: Date = FixedDateProvider.defaultDate) {
        self.now = now
    }
}

/// The real device clock.
nonisolated struct SystemDateProvider: DateProviding {
    var now: Date { Date() }

    func nextChange(after date: Date) -> Date? { RaceTime.calendar.dateInterval(of: .minute, for: date)?.end }
}

extension TimeZone {
    /// All race times are stored and shown in US Eastern time.
    nonisolated static let eastern = TimeZone(identifier: "America/New_York") ?? .current
}
