//
//  ScheduleDayView.swift
//  Staccata
//

import SwiftUI

/// The week strip with the chosen day under it, hour by hour.
struct ScheduleDayView<Switch: View>: View {
    @Binding var day: Date
    @ViewBuilder let viewSwitch: Switch
    @State private var scroll = ScrollPosition(edge: .top)
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Blocks are as tall as their time, so the largest text gets cards instead. Today keeps its now line.
    private var showsCards: Bool { typeSize.isAccessibilitySize && !isToday }

    var body: some View {
        let entries = app.entries(on: day)
        let blocks = showsCards ? [] : app.timelineBlocks(on: day)
        ScrollView {
            Group {
                if !blocks.isEmpty {
                    DayTimeline(day: day, now: app.now, blocks: blocks)
                } else if entries.isEmpty {
                    Text("No sessions today")
                        .font(.body)
                        .foregroundStyle(Color(.inkSecondary))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                } else {
                    VStack(spacing: 10) {
                        ForEach(entries) { SessionCard(entry: $0) }
                    }
                    .padding(.horizontal, Theme.margin)
                    .padding(.top, 10)
                }
            }
            // The week rests a little lower while the page is at its top.
            .padding(.top, PageHeader.drop)
            .padding(.bottom, 24)
            .pageBackground()
        }
        .scrollPosition($scroll)
        .tabBarExpandsAtTop()
        .pageHeader(RaceTime.month(day)) { viewSwitch } pinned: { WeekStrip(day: $day) }
        .onChange(of: day, initial: true) { showNow() }
    }

    private var isToday: Bool { RaceTime.isSameDay(day, app.now) }

    /// Late in the day the now line starts below the screen, so scroll it into view.
    private func showNow() {
        guard isToday else { return scroll.scrollTo(y: 0) }
        let firstHour = DayTimeline.firstHour(of: app.timelineBlocks(on: day), on: day, isToday: true)
        let nowY = (RaceTime.hour(of: app.now, on: day) - Double(firstHour)) * DayTimeline.hourHeight
        scroll.scrollTo(y: max(0, nowY - 240))
    }
}

// MARK: - Week strip

private struct WeekStrip: View {
    @Binding var day: Date
    @State private var shownWeek: Date?
    @Environment(AppModel.self) private var app

    /// The season, one page per week.
    private var weeks: [Date] {
        let days = app.library.weekends.flatMap { [$0.firstDay, $0.lastDay] } + [app.now, day]
        guard let first = days.min(), let last = days.max() else { return [] }
        let start = RaceTime.startOfWeek(first)
        let count = RaceTime.days(from: start, to: last) / 7 + 1
        return (0..<count).map { RaceTime.adding(days: $0 * 7, to: start) }
    }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(weeks, id: \.self) { week in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { offset in
                            DayButton(date: RaceTime.adding(days: offset, to: week), chosen: $day)
                        }
                    }
                    .padding(.horizontal, 12)
                    .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .scrollPosition(id: $shownWeek)
        .frame(height: 80)
        .onAppear { shownWeek = RaceTime.startOfWeek(day) }
        .onChange(of: day) { _, day in
            let week = RaceTime.startOfWeek(day)
            if shownWeek != week { shownWeek = week }
        }
        .onChange(of: shownWeek) { _, week in
            // Swiping by a week keeps the weekday.
            guard let week, week != RaceTime.startOfWeek(day) else { return }
            day = RaceTime.adding(days: RaceTime.days(from: RaceTime.startOfWeek(day), to: day), to: week)
        }
    }
}

private struct DayButton: View {
    let date: Date
    @Binding var chosen: Date
    @Environment(AppModel.self) private var app

    private var isChosen: Bool { RaceTime.isSameDay(date, chosen) }

    var body: some View {
        Button {
            chosen = date
        } label: {
            VStack(spacing: 0) {
                Text(RaceTime.shortWeekday(date))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
                    .frame(height: 16)
                Text("\(RaceTime.dayNumber(date))")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isChosen ? Color(.appBackground) : Color(.ink))
                    .frame(width: 38, height: 38)
                    .background(isChosen ? Color(.ink) : .clear, in: .circle)
                    .padding(.top, 3)
                HStack(spacing: 3) {
                    ForEach(app.series(on: date)) { SeriesMark(series: $0, size: 8) }
                }
                .frame(height: 8)
                .padding(.top, 4)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Seven columns leave no room for larger numbers.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityLabel(app.spokenDay(date))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

// MARK: - Session card

private struct SessionCard: View {
    let entry: SessionEntry
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button {
            app.open(entry, from: track)
        } label: {
            HStack(spacing: 0) {
                CircuitPicture(name: entry.weekend.circuitImage, series: entry.weekend.series, width: 76, trackKey: track)
                    .padding(.trailing, 12)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.weekend.title)
                        .font(.headline)
                        .foregroundStyle(Color(.ink))
                    Text(entry.label)
                        .font(.subheadline)
                        .foregroundStyle(Color(.inkSecondary))
                    if typeSize.isAccessibilitySize { time }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                if !typeSize.isAccessibilitySize { time }
            }
            .padding(.leading, 12)
            .padding(.trailing, 18)
            .padding(.vertical, 8)
            .frame(minHeight: 79)
            .cardBackground(radius: 28)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("\(entry.weekend.title), \(entry.label), \(RaceTime.time(entry.time))")
    }

    private var track: String? { entry.weekend.trackKey(in: "day-\(entry.id)") }

    private var time: some View {
        Text(RaceTime.time(entry.time))
            .font(.body.weight(.medium))
            .monospacedDigit()
            .foregroundStyle(Color(.ink))
            .fixedSize()
    }
}
