//
//  ScheduleMonthView.swift
//  Staccata
//

import SwiftUI

/// A month of race weekends as bars, with the chosen day's races underneath.
struct ScheduleMonthView<Switch: View>: View {
    @Binding var day: Date
    @Binding var month: Date
    @ViewBuilder let viewSwitch: Switch
    @State private var movesForward = true
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                weekdayNames
                MonthGrid(month: month, day: $day)
                    .id(month)
                    .transition(.asymmetric(
                        insertion: .move(edge: movesForward ? .trailing : .leading),
                        removal: .move(edge: movesForward ? .leading : .trailing)
                    ))
                    .contentShape(Rectangle())
                    .gesture(HorizontalPan(onEnd: { distance in
                        if abs(distance) > 60 { move(distance < 0 ? 1 : -1) }
                    }))
                    .accessibilityAction(named: "Next month") { move(1) }
                    .accessibilityAction(named: "Previous month") { move(-1) }
                DayRaces(day: day)
            }
            .padding(.bottom, 24)
            .pageBackground()
        }
        .tabBarExpandsAtTop()
        .pageHeader(RaceTime.month(month)) { viewSwitch }
    }

    private var weekdayNames: some View {
        let monday = RaceTime.startOfWeek(month)
        return HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { offset in
                Text(RaceTime.shortWeekday(RaceTime.adding(days: offset, to: monday)))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
                    .frame(maxWidth: .infinity)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, 12)
        .padding(.top, 4 + PageHeader.drop)
        .padding(.bottom, 4)
        .accessibilityHidden(true)
    }

    private func move(_ months: Int) {
        guard let next = RaceTime.calendar.date(byAdding: .month, value: months, to: month) else { return }
        movesForward = months > 0
        withAnimation(reduceMotion ? nil : Theme.spring) { month = next }
    }
}

// MARK: - Grid

private struct MonthGrid: View {
    let month: Date
    @Binding var day: Date
    @Environment(AppModel.self) private var app

    private var weeks: [Date] {
        guard let interval = RaceTime.calendar.dateInterval(of: .month, for: month) else { return [] }
        var weeks: [Date] = []
        var week = RaceTime.startOfWeek(interval.start)
        while week < interval.end {
            weeks.append(week)
            week = RaceTime.adding(days: 7, to: week)
        }
        return weeks
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(weeks, id: \.self) { week in
                WeekRow(week: week, month: month, day: $day, bars: WeekBar.bars(in: week, month: month, weekends: app.weekends))
            }
        }
        .padding(.horizontal, 12)
    }
}

/// The part of a weekend that falls in one week of the shown month.
private struct WeekBar: Identifiable {
    let weekend: RaceWeekend
    let firstColumn: Int
    let lastColumn: Int
    var lane = 0

    var id: String { weekend.id }

    static func bars(in week: Date, month: Date, weekends: [RaceWeekend]) -> [WeekBar] {
        guard let monthInterval = RaceTime.calendar.dateInterval(of: .month, for: month) else { return [] }
        let first = max(week, monthInterval.start)
        let last = min(RaceTime.adding(days: 6, to: week), RaceTime.adding(days: -1, to: monthInterval.end))
        var laneEnds: [Int] = []
        return weekends
            .filter { $0.firstDay <= last && $0.lastDay >= first }
            .sorted { a, b in
                let ranks = [a, b].map { Series.markOrder.firstIndex(of: $0.series) ?? 0 }
                return (a.firstDay, ranks[0], a.id) < (b.firstDay, ranks[1], b.id)
            }
            .map { weekend in
                var bar = WeekBar(
                    weekend: weekend,
                    firstColumn: RaceTime.days(from: week, to: max(weekend.firstDay, first)),
                    lastColumn: RaceTime.days(from: week, to: min(weekend.lastDay, last))
                )
                if let lane = laneEnds.firstIndex(where: { $0 < bar.firstColumn }) {
                    bar.lane = lane
                    laneEnds[lane] = bar.lastColumn
                } else {
                    bar.lane = laneEnds.count
                    laneEnds.append(bar.lastColumn)
                }
                return bar
            }
    }
}

private struct WeekRow: View {
    let week: Date
    let month: Date
    @Binding var day: Date
    let bars: [WeekBar]
    @Environment(AppModel.self) private var app

    private var height: CGFloat {
        let lanes = (bars.map(\.lane).max() ?? -1) + 1
        return lanes == 0 ? 46 : 42 + CGFloat(lanes) * 20
    }

    var body: some View {
        VStack(spacing: 0) {
            Hairline()
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { offset in
                    dayButton(RaceTime.adding(days: offset, to: week))
                }
            }
            .frame(height: height)
            .overlay { barLayer }
        }
        .padding(.bottom, 0.5)
        // The grid has fixed columns and lanes. The list below shows the same races at full size.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func dayButton(_ date: Date) -> some View {
        let isChosen = RaceTime.isSameDay(date, day)
        let isInMonth = RaceTime.calendar.isDate(date, equalTo: month, toGranularity: .month)
        return Button {
            day = date
        } label: {
            Text("\(RaceTime.dayNumber(date))")
                .font(.body.weight(isChosen ? .bold : .medium))
                .foregroundStyle(isChosen ? Color(.appBackground) : isInMonth ? Color(.ink) : Color(.inkSecondary))
                .frame(width: 28, height: 28)
                .background(isChosen ? Color(.ink) : .clear, in: .circle)
                .padding(.top, 5)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(app.spokenDay(date))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private var barLayer: some View {
        GeometryReader { proxy in
            let column = proxy.size.width / 7
            ForEach(bars) { bar in
                let width = CGFloat(bar.lastColumn - bar.firstColumn + 1) * column - 4
                ViewThatFits(in: .horizontal) {
                    Text(bar.weekend.title).fixedSize()
                    Text(bar.weekend.shortTitle)
                }
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .foregroundStyle(bar.weekend.series.onColor)
                .padding(.horizontal, 8)
                .frame(width: width, height: 18, alignment: .leading)
                .background(bar.weekend.series.color, in: .capsule)
                .offset(x: CGFloat(bar.firstColumn) * column + 2, y: 37 + CGFloat(bar.lane) * 20)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Chosen day

private struct DayRaces: View {
    let day: Date
    @Environment(AppModel.self) private var app

    var body: some View {
        let entries = app.entries(on: day)
        VStack(alignment: .leading, spacing: 0) {
            Text(RaceTime.fullDay(day))
                .font(.title3.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 18)
                .padding(.bottom, 4)
            if entries.isEmpty {
                Text("No sessions today")
                    .font(.body)
                    .foregroundStyle(Color(.inkSecondary))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
            }
            ForEach(entries) { entry in
                if entry != entries.first { Hairline().padding(.leading, 74) }
                let track = entry.weekend.trackKey(in: "month-\(entry.id)")
                Button { app.open(entry, from: track) } label: { DayRaceRow(entry: entry, trackKey: track) }
                    .buttonStyle(.pressable)
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }
}

private struct DayRaceRow: View {
    let entry: SessionEntry
    let trackKey: String?
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    private var live: LiveSnapshot? {
        entry.isRace && app.isLive(entry.weekend) ? app.live.snapshot(entry.weekend.id) : nil
    }

    private var status: String { live?.shortProgress ?? RaceTime.time(entry.time) }

    private var subtitle: String {
        let series = entry.weekend.series.label
        // Only sessions other than the race need to say what they are.
        return entry.isRace ? series : "\(series), \(entry.label)"
    }

    var body: some View {
        HStack(spacing: 8) {
            CircuitPicture(name: entry.weekend.circuitImage, series: entry.weekend.series, width: 66, trackKey: trackKey)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.weekend.title)
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
                if typeSize.isAccessibilitySize { statusLabel }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            if !typeSize.isAccessibilitySize { statusLabel }
        }
        .padding(.vertical, 6)
        .frame(minHeight: 66)
        .accessibilityElement(children: .combine)
    }

    private var statusLabel: some View {
        Text(status)
            .font(.subheadline.weight(.medium))
            .monospacedDigit()
            .foregroundStyle(live == nil ? Color(.inkSecondary) : Color(.ink))
            .fixedSize()
    }
}
