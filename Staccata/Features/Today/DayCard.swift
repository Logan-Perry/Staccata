//
//  DayCard.swift
//  Staccata
//

import SwiftUI
import UIKit

/// The races of a day by the hour: a bar for each on one time axis, and a line for now. Used on Today and on
/// the page of a weekend.
struct DayCard: View {
    let races: [RaceWeekend]
    let day: Date
    let now: Date
    /// The width of the card.
    let width: CGFloat
    var onPanel = false
    let hint: String
    let onSelect: (RaceWeekend) -> Void
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var labelSpace = 36.0

    private var axis: DayAxis { DayAxis(races: races, day: day, now: now, width: width) }
    private var isToday: Bool { RaceTime.isSameDay(day, now) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(races) { largeRow($0) }
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(races) { row($0) }
                }
                .overlay(alignment: .topLeading) { if isToday { nowLine } }
                axisLabels.padding(.top, 4)
            }
        }
        .frame(width: width, alignment: .leading)
        .padding(.top, 10)
        .padding(.bottom, 14)
        // A race that began earlier runs off the left edge of the card.
        .clipShape(RoundedRectangle.card(34))
        .card(onPanel: onPanel)
    }

    // MARK: Rows

    private func row(_ weekend: RaceWeekend) -> some View {
        let race = app.todayRace(weekend)
        let bar = axis.bar(of: weekend)
        let right = width - 20
        let nameWidth = textWidth(race.name, .headline, .semibold), timeWidth = textWidth(race.timelineTime, .body, .regular)
        // The name goes above the bar when there is no room to the right of it.
        let fits = bar.upperBound + 14 + nameWidth + 12 + timeWidth <= right
        let nameX = fits ? bar.upperBound + 14 : max(20, min(bar.lowerBound + 3, right - nameWidth - 12 - timeWidth))
        return button(weekend, race) {
            ZStack(alignment: .topLeading) {
                TimelineBar(series: weekend.series, from: bar.lowerBound, to: bar.upperBound, middle: fits ? 22 : 47)
                HStack(spacing: 0) {
                    name(race)
                    Spacer(minLength: 12)
                    time(race)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: max(0, right - nameX), height: fits ? 44 : 32)
                .offset(x: nameX)
            }
            .frame(width: width, height: fits ? 44 : 62, alignment: .topLeading)
        }
    }

    private func largeRow(_ weekend: RaceWeekend) -> some View {
        let race = app.todayRace(weekend)
        let bar = axis.bar(of: weekend)
        return button(weekend, race) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    name(race)
                    time(race)
                }
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 20)
                TimelineBar(series: weekend.series, from: bar.lowerBound, to: bar.upperBound, middle: 20)
                    .frame(width: width, height: 40, alignment: .topLeading)
            }
        }
    }

    private func button(_ weekend: RaceWeekend, _ race: TodayRace, @ViewBuilder label: () -> some View) -> some View {
        let time = race.timelineTime.prefix(1).lowercased() + race.timelineTime.dropFirst()
        return Button { onSelect(weekend) } label: { label().contentShape(Rectangle()) }
            .buttonStyle(.plain)
            .accessibilityLabel("\(race.name), \(weekend.raceStart > now ? "starts " : "")\(time)")
            .accessibilityHint(hint)
    }

    private func name(_ race: TodayRace) -> some View {
        Text(race.name).font(.headline).foregroundStyle(Color(.ink))
    }

    private func time(_ race: TodayRace) -> some View {
        Text(race.timelineTime).font(.body).foregroundStyle(Color(.inkSecondary))
    }

    /// Whether a name fits next to its bar decides how high a row is, so it is measured up front.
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
                if !isToday || abs(x - nowX) >= labelSpace {
                    Text(label.text)
                        .foregroundStyle(Color(.inkSecondary))
                        .fixedSize()
                        .alignmentGuide(.leading) { $0.width / 2 - min(x, width - 14 - $0.width / 2) }
                }
            }
            if isToday {
                Text("Now")
                    .fontWeight(.semibold)
                    .foregroundStyle(Color(.ink))
                    .fixedSize()
                    .alignmentGuide(.leading) { $0.width / 2 - min(max(nowX, 14 + $0.width / 2), width - 14 - $0.width / 2) }
            }
        }
        .font(.subheadline)
        .frame(width: width, alignment: .topLeading)
        .accessibilityHidden(true)
    }
}

/// Turns hours into places across the card. 8 AM to 6:30 PM, or more when a race needs it.
private struct DayAxis {
    let day: Date
    let first: Double
    let last: Double
    let width: CGFloat
    /// The space between the axis and the edges of the card.
    private static let inset: CGFloat = 12

    init(races: [RaceWeekend], day: Date, now: Date, width: CGFloat) {
        self.day = day
        self.width = width
        let current = RaceTime.isSameDay(day, now) ? [RaceTime.hour(of: now, on: day)] : []
        let starts = races.map { RaceTime.hour(of: $0.raceStart, on: day) }.filter { $0 >= 0 }
        let ends = races.map { min(24, RaceTime.hour(of: $0.raceEnd, on: day)) }
        first = ([8] + (current + starts).map { $0.rounded(.down) }).min() ?? 8
        last = ([18.5] + current + ends).max() ?? 18.5
    }

    func x(hour: Double) -> CGFloat {
        Self.inset + (hour - first) / (last - first) * (width - 2 * Self.inset)
    }

    func x(_ date: Date) -> CGFloat { x(hour: RaceTime.hour(of: date, on: day)) }

    /// From the start to the end of a race. One that began yesterday or ends tomorrow runs off the card.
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
