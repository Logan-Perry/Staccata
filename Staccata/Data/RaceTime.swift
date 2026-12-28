//
//  RaceTime.swift
//  Staccata
//

import Foundation

/// Calendar math and date text. Everything is in US Eastern time, and weeks start on Monday.
nonisolated enum RaceTime {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .eastern
        calendar.locale = Locale(identifier: "en_US")
        calendar.firstWeekday = 2
        return calendar
    }()

    private static let style = Date.FormatStyle(
        locale: Locale(identifier: "en_US"),
        calendar: calendar,
        timeZone: .eastern
    )

    /// "12:10 PM"
    static func time(_ date: Date) -> String {
        plainSpaces(date.formatted(style.hour().minute()))
    }

    /// "10 AM", or "12:30 PM" when it is not on the hour.
    static func shortTime(_ date: Date) -> String { time(date).replacingOccurrences(of: ":00", with: "") }

    /// "9:41"
    static func clock(_ date: Date) -> String {
        time(date).replacingOccurrences(of: " AM", with: "").replacingOccurrences(of: " PM", with: "")
    }

    /// "Sunday, June 28"
    static func fullDay(_ date: Date) -> String { date.formatted(style.weekday(.wide).month(.wide).day()) }

    /// "Sun, Jul 5"
    static func shortDay(_ date: Date) -> String { date.formatted(style.weekday(.abbreviated).month(.abbreviated).day()) }

    /// "Sunday"
    static func weekday(_ date: Date) -> String { date.formatted(style.weekday(.wide)) }

    /// "Sun"
    static func shortWeekday(_ date: Date) -> String { date.formatted(style.weekday(.abbreviated)) }

    /// "June"
    static func month(_ date: Date) -> String { date.formatted(style.month(.wide)) }

    /// "June 28"
    static func monthDay(_ date: Date) -> String { date.formatted(style.month(.wide).day()) }

    static func dayNumber(_ date: Date) -> Int { calendar.component(.day, from: date) }

    static func startOfDay(_ date: Date) -> Date { calendar.startOfDay(for: date) }

    static func isSameDay(_ a: Date, _ b: Date) -> Bool { calendar.isDate(a, inSameDayAs: b) }

    static func adding(days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    static func startOfWeek(_ date: Date) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? startOfDay(date)
    }

    static func startOfMonth(_ date: Date) -> Date {
        calendar.dateInterval(of: .month, for: date)?.start ?? startOfDay(date)
    }

    /// Whole calendar days between two dates.
    static func days(from start: Date, to end: Date) -> Int {
        calendar.dateComponents([.day], from: startOfDay(start), to: startOfDay(end)).day ?? 0
    }

    /// Hours since midnight on `day`, which can be negative or above 24.
    static func hour(of date: Date, on day: Date) -> Double {
        date.timeIntervalSince(startOfDay(day)) / 3600
    }

    /// "2 h 29 min", "29 min", or "7 days" when it is more than a day away.
    static func countdown(from now: Date, to date: Date) -> String {
        let minutes = max(0, Int((date.timeIntervalSince(now) / 60).rounded(.up)))
        if minutes > 24 * 60 {
            let count = max(1, days(from: now, to: date))
            return count == 1 ? "1 day" : "\(count) days"
        }
        if minutes < 60 { return "\(minutes) min" }
        return minutes % 60 == 0 ? "\(minutes / 60) h" : "\(minutes / 60) h \(minutes % 60) min"
    }

    /// Turns "2026-06-28" into midnight Eastern on that day.
    static func day(from text: String) -> Date? {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    /// "2026-06-28", the other way around.
    static func dayText(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// The formatter puts a narrow space before AM and PM. The design uses a normal one.
    private static func plainSpaces(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{202F}", with: " ")
    }
}

/// Text for gaps between cars.
nonisolated enum GapText {
    /// "+13.6s", or "+1:01.0" from a minute up.
    static func gap(_ seconds: Double) -> String {
        "+" + length(seconds)
    }

    /// "6.3 seconds" or "2 min 22.4 seconds", for VoiceOver.
    static func spoken(_ seconds: Double) -> String {
        let minutes = Int(seconds) / 60
        let rest = (seconds - Double(minutes * 60)).formatted(.number.precision(.fractionLength(1)))
        return minutes == 0 ? "\(rest) seconds" : "\(minutes) min \(rest) seconds"
    }

    /// "49.2s", or "2:22.4" from a minute up.
    static func length(_ seconds: Double) -> String {
        let tenths = Int((seconds * 10).rounded())
        if tenths < 600 { return "\(tenths / 10).\(tenths % 10)s" }
        let rest = tenths % 600
        return "\(tenths / 600):\(rest / 10 < 10 ? "0" : "")\(rest / 10).\(rest % 10)"
    }
}
