//
//  ScheduleDaysView.swift
//  Staccata
//

import SwiftUI

/// The Schedule tab before the redesign: one day at a time, or a whole month. Not shown anywhere now, and kept
/// until it is certain that the day view with the hours does not come back.
struct ScheduleDaysView: View {
    enum Mode { case day, month }

    @State private var mode: Mode
    @State private var chosenDay: Date?
    @State private var shownMonth: Date?
    @Environment(AppModel.self) private var app

    init(mode: Mode = .day, day: Date? = nil) {
        _mode = State(initialValue: mode)
        _chosenDay = State(initialValue: day.map(RaceTime.startOfDay))
    }

    private var today: Date { RaceTime.startOfDay(app.now) }
    private var day: Date { chosenDay ?? today }
    private var month: Date { shownMonth ?? RaceTime.startOfMonth(day) }

    var body: some View {
        Group {
            switch mode {
            case .day:
                ScheduleDayView(day: Binding(get: { day }, set: { chosenDay = $0 })) { viewSwitch }
            case .month:
                ScheduleMonthView(
                    day: Binding(get: { day }, set: { chosenDay = $0 }),
                    month: Binding(get: { month }, set: { shownMonth = $0 })
                ) { viewSwitch }
            }
        }
        .background(Color(.appBackground))
        .sensoryFeedback(.selection, trigger: day)
        .sensoryFeedback(.selection, trigger: mode)
        .onChange(of: app.shell.scheduleResets) {
            chosenDay = nil
            shownMonth = nil
        }
    }

    /// Day and month in one glass group.
    private var viewSwitch: some View {
        HStack(spacing: 0) {
            switchButton(.day, symbol: "rectangle.grid.1x2", label: "Day view")
            switchButton(.month, symbol: "calendar", label: "Month view")
        }
        .padding(.horizontal, 2)
        .headerGlass(in: Capsule())
    }

    private func switchButton(_ target: Mode, symbol: String, label: String) -> some View {
        Button {
            shownMonth = nil
            mode = target
        } label: {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color(.ink))
                .frame(width: 38, height: 38)
                .background(Color(.ink).opacity(mode == target ? 0.13 : 0), in: .circle)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
        .accessibilityAddTraits(mode == target ? .isSelected : [])
    }
}

extension AppModel {
    /// Every session of a followed series on one day, by time.
    func entries(on day: Date) -> [SessionEntry] {
        weekends.flatMap(\.entries)
            .filter { RaceTime.isSameDay($0.time, day) }
            .sorted { ($0.time, $0.id) < ($1.time, $1.id) }
    }

    /// The series with a session on a day, in the order their marks are drawn.
    func series(on day: Date) -> [Series] {
        let found = Set(entries(on: day).map(\.weekend.series))
        return Series.markOrder.filter(found.contains)
    }

    /// A race opens the live race, its result or its page. Other sessions open the race page.
    func open(_ entry: SessionEntry, from track: String? = nil) {
        if entry.isRace {
            open(entry.weekend, from: track)
        } else {
            shell.push(.race(weekendID: entry.weekend.id), from: track)
        }
    }

    /// "Friday June 26, Formula 1"
    func spokenDay(_ day: Date) -> String {
        let names = series(on: day).map(\.label)
        let sessions = names.isEmpty ? "no sessions" : names.joined(separator: ", ")
        return "\(RaceTime.weekday(day)) \(RaceTime.monthDay(day)), \(sessions)"
    }
}

#if DEBUG
#Preview("Day") {
    NavigationStack { ScheduleDaysView() }.loadedPreview()
}
#Preview("Month") {
    NavigationStack { ScheduleDaysView(mode: .month) }.loadedPreview()
}
#Preview("Month, dark") {
    NavigationStack { ScheduleDaysView(mode: .month) }.loadedPreview().preferredColorScheme(.dark)
}
#Preview("No sessions") {
    NavigationStack { ScheduleDaysView(day: RaceTime.day(from: "2026-06-24")) }.loadedPreview()
}
#endif
