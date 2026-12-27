//
//  TodayTimeline.swift
//  Staccata
//

import SwiftUI
import UIKit

/// Every race today on one time axis. Tapping a race shows it at the top of the page.
struct TodayTimeline: View {
    let races: [RaceWeekend]
    let now: Date
    let width: CGFloat
    let selectedID: String?
    let onSelect: (RaceWeekend) -> Void
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .footnote) private var labelSpace = 32.0
    @ScaledMetric(relativeTo: .title2) private var headingLine = 28.0
    @ScaledMetric(relativeTo: .footnote) private var axisLine = 18.0

    private var axis: DayAxis { DayAxis(races: races, now: now, width: width) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Your \(RaceTime.weekday(now))")
                .font(.title2.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .frame(minHeight: headingLine)
                .padding(.horizontal, Theme.textMargin)
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(races) { largeRow($0) }
                }
                .padding(.top, 10)
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(races) { row($0) }
                }
                .overlay(alignment: .topLeading) { nowLine }
                .padding(.top, 1)
                axisLabels.padding(.top, 5)
            }
        }
        .frame(width: width, alignment: .leading)
    }

    // MARK: Rows

    private func row(_ weekend: RaceWeekend) -> some View {
        let race = app.todayRace(weekend)
        let bar = axis.bar(of: weekend)
        let labelWidth = textWidth(race.name, .headline, .semibold) + 8 + textWidth(race.timelineTime, .subheadline, .regular)
        let right = width - Theme.textMargin
        let fits = bar.upperBound + 12 + labelWidth <= right
        let middle: CGFloat = fits ? 22 : 45
        // A race late in the day keeps its label on the screen.
        let labelX = fits ? bar.upperBound + 12 : max(Theme.textMargin, min(bar.lowerBound + 3, right - labelWidth))
        return button(weekend, race) {
            ZStack(alignment: .topLeading) {
                TimelineBar(series: weekend.series, from: bar.lowerBound, to: bar.upperBound, middle: middle)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    name(race)
                    time(race)
                }
                .lineLimit(1)
                .fixedSize()
                .frame(height: fits ? 44 : 30)
                .offset(x: labelX)
            }
            .frame(width: width, height: fits ? 44 : 56, alignment: .topLeading)
        }
    }

    private func largeRow(_ weekend: RaceWeekend) -> some View {
        let race = app.todayRace(weekend)
        let bar = axis.bar(of: weekend)
        return button(weekend, race) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    name(race)
                    if weekend.raceStart > now {
                        Text("Starts \(race.timelineTime)").font(.subheadline).foregroundStyle(Color(.inkSecondary))
                    } else {
                        time(race)
                    }
                }
                .multilineTextAlignment(.leading)
                .padding(.horizontal, Theme.textMargin)
                ZStack(alignment: .topLeading) {
                    TimelineBar(series: weekend.series, from: bar.lowerBound, to: bar.upperBound, middle: 20)
                    Rectangle()
                        .fill(Color(.ink))
                        .frame(width: 2, height: 26)
                        .offset(x: axis.x(now) - 1, y: 7)
                }
                .frame(width: width, height: 40, alignment: .topLeading)
            }
        }
    }

    private func button(_ weekend: RaceWeekend, _ race: TodayRace, @ViewBuilder label: () -> some View) -> some View {
        let isSelected = weekend.id == selectedID
        return Button { onSelect(weekend) } label: { label().contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .accessibilityLabel("\(race.name), \(weekend.raceStart > now ? "starts " : "")\(race.timelineTime.prefix(1).lowercased() + race.timelineTime.dropFirst())")
            .accessibilityHint("Shows this race above")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func name(_ race: TodayRace) -> some View {
        let isSelected = race.weekend.id == selectedID
        return Text(race.name)
            .font(.headline.weight(isSelected ? .semibold : .regular))
            .foregroundStyle(isSelected ? Color(.ink) : Color(.inkSecondary))
    }

    private func time(_ race: TodayRace) -> some View {
        Text(race.timelineTime)
            .font(.subheadline)
            .foregroundStyle(Color(.inkSecondary))
    }

    /// Whether a label fits next to its bar decides how high a row is, so it is measured up front. The name
    /// always counts as semibold, or a row could change its height when it is chosen.
    private func textWidth(_ text: String, _ style: UIFont.TextStyle, _ weight: UIFont.Weight) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(typeSize))
        let size = UIFont.preferredFont(forTextStyle: style, compatibleWith: traits).pointSize
        return (text as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: weight)]).width.rounded(.up)
    }

    // MARK: Axis

    private var nowLine: some View {
        Rectangle()
            .fill(Color(.ink))
            .frame(width: 2)
            .frame(maxHeight: .infinity)
            .offset(x: axis.x(now) - 1)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var axisLabels: some View {
        let nowX = axis.x(now)
        return ZStack(alignment: .topLeading) {
            // Gives the row its height.
            Text(" ").frame(maxWidth: .infinity)
            ForEach(axis.labels, id: \.hour) { label in
                let x = axis.x(hour: Double(label.hour))
                if abs(x - nowX) >= labelSpace {
                    Text(label.text)
                        .foregroundStyle(Color(.inkSecondary))
                        .fixedSize()
                        .alignmentGuide(.leading) { $0.width / 2 - min(x, width - 4 - $0.width / 2) }
                }
            }
            Text("Now")
                .fontWeight(.semibold)
                .foregroundStyle(Color(.ink))
                .fixedSize()
                .alignmentGuide(.leading) { $0.width / 2 - min(max(nowX, 4 + $0.width / 2), width - 4 - $0.width / 2) }
        }
        .font(.footnote)
        .frame(width: width, alignment: .topLeading)
        .frame(minHeight: axisLine)
        .accessibilityHidden(true)
    }
}

/// Turns hours into places across the screen. 8:00 AM to 6:30 PM, or more when a race needs it.
private struct DayAxis {
    let day: Date
    let first: Double
    let last: Double
    let width: CGFloat
    /// The space between the axis and the edges of the screen.
    private static let inset: CGFloat = 8

    init(races: [RaceWeekend], now: Date, width: CGFloat) {
        day = now
        self.width = width
        let current = RaceTime.hour(of: now, on: now)
        let starts = races.map { RaceTime.hour(of: $0.raceStart, on: now) }.filter { $0 >= 0 }
        let ends = races.map { min(24, RaceTime.hour(of: $0.raceEnd, on: now)) }
        first = ([8, current.rounded(.down)] + starts.map { $0.rounded(.down) }).min() ?? 8
        last = ([18.5, current] + ends).max() ?? 18.5
    }

    func x(hour: Double) -> CGFloat {
        Self.inset + (hour - first) / (last - first) * (width - 2 * Self.inset)
    }

    func x(_ date: Date) -> CGFloat { x(hour: RaceTime.hour(of: date, on: day)) }

    /// From the start to the end of a race. One that began yesterday or ends tomorrow runs off the screen.
    func bar(of weekend: RaceWeekend) -> ClosedRange<CGFloat> {
        let startHour = RaceTime.hour(of: weekend.raceStart, on: day), endHour = RaceTime.hour(of: weekend.raceEnd, on: day)
        let start = startHour < first ? -60 : x(hour: startHour)
        let end = endHour > last ? width + 60 : x(hour: endHour)
        return start...max(end, start + 36)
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
