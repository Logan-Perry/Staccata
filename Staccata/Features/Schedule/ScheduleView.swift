//
//  ScheduleView.swift
//  Staccata
//

import SwiftUI

/// The Schedule tab: every weekend with races, from this one to the end of the season.
struct ScheduleView: View {
    private enum Drop { case calendar, filter }

    @State private var showsEarlier = false
    @State private var visible: Date?
    @State private var scrolled: CGFloat = 0
    @State private var drop: Drop?
    @State private var month: Date?
    @State private var position = ScrollPosition(idType: Date.self)
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var all: [RaceWeek] {
        RaceWeek.all(app.weekends.filter { !app.shell.hiddenInSchedule.contains($0.series) })
    }

    private var isCollapsed: Bool { scrolled >= PageHeader.collapse }
    private var animation: Animation { reduceMotion ? .easeInOut(duration: 0.15) : .spring(response: 0.3, dampingFraction: 0.86) }

    var body: some View {
        let all = all
        let weeks = showsEarlier ? all : all.filter { $0.end > app.now }
        let current = all.first { $0.end > app.now }
        let shown = weeks.first { $0.id == visible } ?? weeks.first
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(Array(weeks.enumerated()), id: \.element.id) { index, week in
                    VStack(alignment: .leading, spacing: 0) {
                        if index == 0 {
                            if weeks.count < all.count { earlierButton(all: all, current: current) }
                        } else if RaceTime.month(week.mainDay) != RaceTime.month(weeks[index - 1].mainDay) {
                            SectionHeading(title: RaceTime.month(week.mainDay), top: 28, bottom: 12)
                        }
                        WeekCard(week: week).padding(.horizontal, Theme.margin)
                    }
                    .id(week.id)
                }
                if weeks.isEmpty { EmptyNote(text: "No races for the series you follow.") }
            }
            .scrollTargetLayout()
            .padding(.bottom, 24)
            .pageBackground()
        }
        .onScrollTargetVisibilityChange(idType: Date.self, threshold: 0.35) { visible = $0.min() }
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            min(geometry.contentOffset.y + geometry.contentInsets.top, PageHeader.collapse)
        } action: { _, y in
            scrolled = y
        }
        .scrollPosition($position, anchor: .top)
        .tabBarExpandsAtTop()
        // Only here for the system's soft edge. The title and the button are above the page.
        .safeAreaBar(edge: .top, spacing: 0) {
            Color.clear.frame(height: PageHeader.barHeight).allowsHitTesting(false)
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
        .scrollEdgeEffectHidden(!isCollapsed, for: .top)
        .overlay { if let drop { dropped(drop, shown: shown, all: all) } }
        .overlay(alignment: .topLeading) { title(shown) }
        .overlay(alignment: .topTrailing) { filterButton }
        .background(Color(.appBackground))
        .navigationTitle("Schedule")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .sensoryFeedback(.selection, trigger: app.shell.hiddenInSchedule)
        .onChange(of: app.shell.scheduleResets) {
            drop = nil
            withAnimation(reduceMotion ? nil : Theme.spring) {
                if showsEarlier, let current { position.scrollTo(id: current.id, anchor: .top) } else { position.scrollTo(edge: .top) }
            }
        }
    }

    private func earlierButton(all: [RaceWeek], current: RaceWeek?) -> some View {
        Button {
            let last = all.last { $0.end <= app.now }
            showsEarlier = true
            // The newest of the earlier weekends comes into view, right above where the list was.
            Task { if let last { position.scrollTo(id: last.id, anchor: .top) } }
        } label: {
            Text("Earlier Races")
                .font(.body)
                .foregroundStyle(Color(.brandAccent))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.textMargin)
        .padding(.top, -10)
    }

    // MARK: Header

    /// The month, or a small capsule with the weekend once the page has scrolled. Both open the calendar.
    private func title(_ week: RaceWeek?) -> some View {
        let day = week?.mainDay ?? app.now
        return ZStack(alignment: .topLeading) {
            Button { toggle(.calendar) } label: {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(RaceTime.month(day)).font(.largeTitle.bold()).foregroundStyle(Color(.ink))
                    Image(systemName: "chevron.down").font(.headline).foregroundStyle(Color(.inkSecondary))
                }
                .lineLimit(1)
                .frame(height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.leading, Theme.textMargin)
            .opacity(isCollapsed ? 0 : 1)
            .offset(y: -max(scrolled, 0))
            .allowsHitTesting(!isCollapsed)
            .accessibilityHidden(isCollapsed)
            .accessibilityAddTraits(.isHeader)
            if let week {
                Button { toggle(.calendar) } label: { capsule(week) }
                    .headerGlass(in: Capsule())
                    .padding(.leading, Theme.margin)
                    .opacity(isCollapsed ? 1 : 0)
                    .scaleEffect(isCollapsed || reduceMotion ? 1 : 0.9, anchor: .leading)
                    .allowsHitTesting(isCollapsed)
                    .accessibilityHidden(!isCollapsed)
            }
        }
        // Texts in a bar do not grow without end.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .animation(animation, value: isCollapsed)
        .accessibilityElement(children: .contain)
        .accessibilityHint("Opens the calendar")
    }

    private func capsule(_ week: RaceWeek) -> some View {
        HStack(spacing: 8) {
            if let race = week.races.first {
                CircuitPicture(name: race.circuitImage, series: race.series, width: 46, fallbackRadius: 8)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text(week.id == RaceWeek.monday(of: app.now) ? "This weekend" : RaceTime.monthDay(week.mainDay))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                Text(week.races.count == 1 ? "1 race" : "\(week.races.count) races")
                    .font(.footnote)
                    .foregroundStyle(Color(.inkSecondary))
            }
            Image(systemName: "chevron.down").font(.footnote.weight(.semibold)).foregroundStyle(Color(.inkSecondary))
        }
        .lineLimit(1)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, 12)
        .frame(height: 44)
        .contentShape(Capsule())
    }

    private var filterButton: some View {
        let isFiltered = !app.shell.hiddenInSchedule.isEmpty
        return Button { toggle(.filter) } label: {
            Image(systemName: isFiltered ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color(.ink))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .headerGlass()
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.trailing, Theme.margin)
        .accessibilityLabel("Choose series")
        .accessibilityValue(isFiltered ? "Some are off" : "All are on")
    }

    // MARK: Calendar and filter

    private func toggle(_ target: Drop) {
        withAnimation(animation) {
            if drop != target { month = nil }
            drop = drop == target ? nil : target
        }
    }

    private func close() { withAnimation(animation) { drop = nil } }

    private func dropped(_ drop: Drop, shown: RaceWeek?, all: [RaceWeek]) -> some View {
        ZStack(alignment: .top) {
            Color.black.opacity(0.18)
                .ignoresSafeArea()
                .onTapGesture(perform: close)
                .accessibilityHidden(true)
            Group {
                switch drop {
                case .calendar:
                    MonthCalendar(
                        month: Binding(
                            get: { month ?? RaceTime.startOfMonth(shown?.mainDay ?? app.now) }, set: { month = $0 }
                        ),
                        weeks: all
                    ) { show(day: $0, in: all) }
                case .filter:
                    SeriesFilter()
                }
            }
            .glassEffect(.regular.tint(Color(.card).opacity(0.75)), in: .rect(cornerRadius: 30, style: .continuous))
            .padding(.horizontal, Theme.margin)
            .frame(maxWidth: 500)
            .padding(.top, PageHeader.barHeight - 4)
            .accessibilityAddTraits(.isModal)
            .accessibilityAction(.escape, close)
        }
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
    }

    /// Scrolls to the weekend of a day, or to the next one after it.
    private func show(day: Date, in all: [RaceWeek]) {
        close()
        let monday = RaceWeek.monday(of: day)
        guard let week = all.first(where: { $0.id >= monday }) ?? all.last else { return }
        if week.end <= app.now { showsEarlier = true }
        Task {
            withAnimation(reduceMotion ? nil : Theme.spring) { position.scrollTo(id: week.id, anchor: .top) }
        }
    }
}

// MARK: - Weekend card

/// One weekend: its tracks and a row per race. The top opens the weekend, a row opens its race.
private struct WeekCard: View {
    let week: RaceWeek
    @Environment(AppModel.self) private var app

    var body: some View {
        let place = "week-\(week.id.timeIntervalSince1970)"
        VStack(alignment: .leading, spacing: 0) {
            Button {
                app.shell.push(.weekend(week.id))
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    SplitRow(alignment: .firstTextBaseline) {
                        Text(week.title(now: app.now))
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Color(.ink))
                    } trailing: {
                        HStack(spacing: 9) {
                            Text(week.detail(now: app.now)).font(.subheadline).foregroundStyle(Color(.inkSecondary))
                            Chevron()
                        }
                    }
                    TrackRow(races: week.races, height: week.races.count > 2 ? 104 : 132, place: place).padding(.vertical, 8)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens the weekend")
            ForEach(week.races) { weekend in
                Button {
                    app.open(weekend, from: weekend.trackKey(in: place))
                } label: {
                    ListRow(name: weekend.spokenName, value: value(weekend), showsLine: weekend != week.races.first) {
                        SmallHelmet(series: weekend.series)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 8)
        .cardBackground(radius: 34)
    }

    /// "Live, lap 32", "Ends 10:30", "10 AM", or "Mon 3 PM" on another day than the rest.
    private func value(_ weekend: RaceWeekend) -> String {
        let race = app.todayRace(weekend)
        if let live = race.live, live.isLaps { return "Live, lap \(live.lap)" }
        guard weekend.raceStart > app.now else { return race.timelineTime }
        let time = RaceTime.shortTime(weekend.raceStart)
        return RaceTime.isSameDay(weekend.raceStart, week.mainDay) ? time : "\(RaceTime.shortWeekday(weekend.raceStart)) \(time)"
    }
}

// MARK: - Calendar

/// One month, with a dash in the color of the series under every day with a race.
private struct MonthCalendar: View {
    @Binding var month: Date
    let weeks: [RaceWeek]
    let onPick: (Date) -> Void
    @Environment(AppModel.self) private var app

    private var races: [RaceWeekend] { weeks.flatMap(\.races) }

    private var days: [Date?] {
        guard let interval = RaceTime.calendar.dateInterval(of: .month, for: month) else { return [] }
        let empty = RaceTime.days(from: RaceTime.startOfWeek(interval.start), to: interval.start)
        let count = RaceTime.days(from: interval.start, to: interval.end)
        return Array(repeating: nil, count: empty) + (0..<count).map { RaceTime.adding(days: $0, to: interval.start) }
    }

    /// On the day a race starts, and on the day it ends.
    private func series(on day: Date) -> [Series] {
        let found = Set(races.filter {
            RaceTime.isSameDay($0.raceStart, day) || $0.raceEndIsKnown && RaceTime.isSameDay($0.raceEnd, day)
        }.map(\.series))
        return Series.markOrder.filter(found.contains)
    }

    private func moved(_ months: Int) -> Date? {
        guard let next = RaceTime.calendar.date(byAdding: .month, value: months, to: month),
              let first = races.map(\.raceStart).min(), let last = races.map(\.raceStart).max(),
              next >= RaceTime.startOfMonth(first), next <= last else { return nil }
        return next
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 0) {
                Text("\(RaceTime.month(month)) \(RaceTime.calendar.component(.year, from: month).formatted(.number.grouping(.never)))")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                arrow("chevron.left", "Previous month", moved(-1))
                arrow("chevron.right", "Next month", moved(1))
            }
            .padding(.leading, 12)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 0) {
                ForEach(0..<7, id: \.self) { offset in
                    Text(RaceTime.shortWeekday(RaceTime.adding(days: offset, to: RaceTime.startOfWeek(month))))
                        .font(.footnote)
                        .foregroundStyle(Color(.inkSecondary))
                        .accessibilityHidden(true)
                }
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day { cell(day) } else { Color.clear.frame(height: 46) }
                }
            }
        }
        // Seven columns leave no room for larger numbers.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private func arrow(_ symbol: String, _ label: String, _ target: Date?) -> some View {
        Button { if let target { month = target } } label: {
            Image(systemName: symbol)
                .font(.headline)
                .foregroundStyle(Color(.brandAccent))
                .opacity(target == nil ? 0.35 : 1)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(target == nil)
        .accessibilityLabel(label)
    }

    private func cell(_ day: Date) -> some View {
        let series = series(on: day)
        let isToday = RaceTime.isSameDay(day, app.now)
        let names = series.isEmpty ? "no races" : series.map(\.label).joined(separator: ", ")
        return Button { onPick(day) } label: {
            VStack(spacing: 1) {
                Text("\(RaceTime.dayNumber(day))")
                    .font(series.isEmpty ? .body : .headline)
                    .foregroundStyle(isToday ? Color(.appBackground) : series.isEmpty ? Color(.inkSecondary) : Color(.ink))
                    .frame(width: 32, height: 32)
                    .background(isToday ? Color(.ink) : .clear, in: .circle)
                // Shapes, because the blues of WEC and NASCAR are too close at this size.
                HStack(spacing: 2) {
                    ForEach(series) { SeriesMark(series: $0, size: 7, color: $0.tickColor) }
                }
                .frame(height: 7)
            }
            .frame(maxWidth: .infinity, minHeight: 46, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(RaceTime.fullDay(day)), \(names)" + (isToday ? ", today" : ""))
        .accessibilityHint("Shows the weekend")
    }
}

// MARK: - Filter

/// Turns series on and off for this tab.
private struct SeriesFilter: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let followed = Series.allCases.filter(app.settings.follows)
        let hidden = app.shell.hiddenInSchedule
        VStack(alignment: .leading, spacing: 4) {
            let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: typeSize.isAccessibilitySize ? 2 : 5)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(followed) { series in
                    let isOn = !hidden.contains(series)
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) { app.shell.hiddenInSchedule.formSymmetricDifference([series]) }
                    } label: {
                        VStack(spacing: 6) {
                            SmallHelmet(series: series, width: 50)
                                .grayscale(isOn ? 0 : 1)
                                .opacity(isOn ? 1 : 0.4)
                            Text(app.library.news?.filters.first { $0.series == series }?.label ?? series.label)
                                .font(.footnote)
                                .foregroundStyle(isOn ? Color(.ink) : Color(.inkSecondary))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity, minHeight: 72)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(series.label)
                    .accessibilityValue(isOn ? "On" : "Off")
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
            Button {
                withAnimation(.easeOut(duration: 0.2)) { app.shell.hiddenInSchedule = [] }
            } label: {
                Text("Show All Series")
                    .font(.body)
                    .foregroundStyle(Color(.brandAccent))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.leading, 12)
        }
        .padding(.horizontal, 8)
        .padding(.top, 14)
        .padding(.bottom, 2)
    }
}

#if DEBUG
#Preview("List, light") { PreviewApp(tab: .schedule) }
#Preview("List, dark") { PreviewApp(tab: .schedule).preferredColorScheme(.dark) }
#Preview("One series") { PreviewApp(tab: .schedule) { $0.shell.hiddenInSchedule = [.f1, .wec, .gtwc, .imsa, .nascar] } }
#Preview("Largest text") { PreviewApp(tab: .schedule).dynamicTypeSize(.accessibility5) }
#endif
