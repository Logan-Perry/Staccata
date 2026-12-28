//
//  DayAxis.swift
//  Staccata
//

import SwiftUI
import UIKit

/// Turns hours into places across the card. 8 AM to 6:30 PM, or more when a race needs it.
struct DayAxis {
    let day: Date
    let first: Double
    let last: Double
    let width: CGFloat
    /// The space between the axis and the edges of the card.
    private let inset: CGFloat
    private let shortestBar: CGFloat

    init(races: [RaceWeekend], day: Date, now: Date, width: CGFloat, inset: CGFloat = 12, shortestBar: CGFloat = 36) {
        self.day = day
        self.inset = inset
        self.shortestBar = shortestBar
        self.width = width
        let current = RaceTime.isSameDay(day, now) ? [RaceTime.hour(of: now, on: day)] : []
        let starts = races.map { RaceTime.hour(of: $0.raceStart, on: day) }.filter { $0 >= 0 }
        let ends = races.map { min(24, RaceTime.hour(of: $0.raceEnd, on: day)) }
        first = ([8] + (current + starts).map { $0.rounded(.down) }).min() ?? 8
        last = ([18.5] + current + ends).max() ?? 18.5
    }

    func x(hour: Double) -> CGFloat {
        inset + (hour - first) / (last - first) * (width - 2 * inset)
    }

    func x(_ date: Date) -> CGFloat { x(hour: RaceTime.hour(of: date, on: day)) }

    /// From the start to the end of a race. One that began yesterday or ends tomorrow runs off the card.
    func bar(of weekend: RaceWeekend) -> ClosedRange<CGFloat> {
        let startHour = RaceTime.hour(of: weekend.raceStart, on: day), endHour = RaceTime.hour(of: weekend.raceEnd, on: day)
        let start = startHour < first ? -60 : x(hour: startHour)
        let end = endHour > last ? width + 60 : x(hour: endHour)
        return start...max(end, start + shortestBar)
    }

    /// "Noon", "2", "4" and "6 PM".
    var labels: [(hour: Int, text: String)] {
        let hours = Array(stride(from: 12, through: Int(last), by: 2))
        return hours.map { hour in
            let text = hour == 12 ? "Noon" : hour == 24 ? "12 AM" : "\(hour - 12)" + (hour == hours.last ? " PM" : "")
            return (hour, text)
        }
    }
}

/// Whether a name fits next to its bar decides how high a row is, so it is measured up front.
enum TextWidth {
    static func of(_ text: String, _ style: UIFont.TextStyle, _ weight: UIFont.Weight, _ typeSize: DynamicTypeSize) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(typeSize))
        let size = UIFont.preferredFont(forTextStyle: style, compatibleWith: traits).pointSize
        return (text as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: weight)]).width.rounded(.up)
    }
}
