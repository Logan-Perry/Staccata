//
//  TodayView.swift
//  Staccata
//

import SwiftUI

/// The first tab: a card for every race today, what matters now, and what comes next.
struct TodayView: View {
    /// The race card in view. `nil` means the first.
    @State private var selectedID: String?
    @State private var dayID: Date?
    @State private var storyID: String?
    @State private var showsEditor = false
    @State private var width: CGFloat = 402
    @State private var position = ScrollPosition(edge: .top)
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var now: Date { app.now }

    /// Races that run at some point today, with live lap races first.
    private var todaysRaces: [RaceWeekend] {
        let live = app.liveWeekends
        let others = app.weekends.filter { weekend in
            let isToday = RaceTime.isSameDay(weekend.raceStart, now) || RaceTime.isSameDay(weekend.raceEnd, now)
            return isToday && !live.contains(weekend)
        }
        return live + others
    }

    private var isRaceDay: Bool { todaysRaces.contains { $0.raceEnd > now } }

    /// The races of today, or the next one on a quiet day.
    private var cards: [RaceWeekend] {
        isRaceDay ? todaysRaces : app.weekends.first { $0.raceStart > now }.map { [$0] } ?? []
    }

    private var selected: RaceWeekend? { cards.first { $0.id == selectedID } ?? cards.first }

    /// The next two days after today that have races.
    private var nextDays: [ComingDay] {
        let tomorrow = RaceTime.adding(days: 1, to: RaceTime.startOfDay(now))
        // On a quiet day the next race is already at the top.
        let races = app.weekends.filter { $0.raceStart >= tomorrow && (isRaceDay || $0 != cards.first) }
        let days = Dictionary(grouping: races) { RaceTime.startOfDay($0.raceStart) }
        return days.keys.sorted().prefix(2).map { ComingDay(date: $0, races: days[$0] ?? []) }
    }

    /// The lead story, and three headlines about the series that race today first.
    private var stories: [Story] {
        let series = todaysRaces.map(\.series)
        let ranked = app.headlines.enumerated().sorted { a, b in
            let ranks = [a, b].map { series.firstIndex(of: $0.element.series) ?? series.count }
            return (ranks[0], a.offset) < (ranks[1], b.offset)
        }
        let lead = app.library.news.map { [Story.own($0.lead)] } ?? []
        return Array((lead + ranked.map { .headline($0.element) }).prefix(4))
    }

    /// Races from the last seven days.
    private var missed: [RaceWeekend] {
        let weekAgo = RaceTime.adding(days: -7, to: now)
        return app.weekends.filter { $0.raceEnd <= now && $0.raceEnd > weekAgo }.sorted { $0.raceEnd > $1.raceEnd }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(app.settings.homeSections) { section($0) }
                editButton
            }
            .padding(.top, 2)
            .padding(.bottom, 24)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .pageBackground()
        }
        .modifier(LiveBarOnScroll())
        .scrollPosition($position)
        .tabBarExpandsAtTop()
        .pageHeader("Your \(RaceTime.weekday(now))") { ProfileButton() }
        .background(Color(.appBackground))
        .sensoryFeedback(.selection, trigger: selectedID)
        .sheet(isPresented: $showsEditor) { EditHomeView() }
        .onChange(of: cards.map(\.id)) { _, ids in
            if let selectedID, !ids.contains(selectedID) { self.selectedID = nil }
        }
    }

    // MARK: Sections

    @ViewBuilder
    private func section(_ section: HomeSection) -> some View {
        switch section {
        case .raceCards:
            if cards.isEmpty {
                EmptyNote(text: "No races for the series you follow.")
            } else {
                CardRow(items: cards, width: width, selection: $selectedID) { RaceCard(weekend: $0) }
            }
            if !isRaceDay, !missed.isEmpty { MissedCard(races: missed).padding(.top, 10) }
        case .whatMatters:
            ZStack(alignment: .top) {
                if let selected, let note = app.todayRace(selected).note {
                    NoteCard(note: note)
                        .padding(.top, 10)
                        .id(selected.id)
                        .transition(.opacity)
                }
            }
            .animation(.easeInOut(duration: 0.25), value: selected)
        case .byTheHour:
            if isRaceDay, todaysRaces.count > 1 {
                DayCard(
                    races: todaysRaces, day: now, now: now, width: max(0, width - 2 * Theme.margin), hint: "Shows this race"
                ) { show($0) }
                    .padding(.horizontal, Theme.margin)
                    .padding(.top, 10)
            }
        case .comingUp:
            if !nextDays.isEmpty {
                SectionHeading(title: "Coming up", actionTitle: "See Schedule", actionWeight: .regular, top: 44, bottom: 13) {
                    app.shell.showSchedule()
                }
                CardRow(items: nextDays, width: width, selection: $dayID) { ComingDayCard(day: $0) }
            }
        case .worthReading:
            if !stories.isEmpty {
                SectionHeading(title: "Worth reading", actionTitle: "All News", actionWeight: .regular, top: 44, bottom: 13) {
                    app.shell.select(.news)
                }
                CardRow(items: stories, width: width, selection: $storyID) { StoryCard(story: $0) }
            }
        }
    }

    private var editButton: some View {
        Button { showsEditor = true } label: {
            Text("Edit Home")
                .font(.headline)
                .foregroundStyle(Color(.ink))
                .padding(.horizontal, 22)
                .frame(minHeight: 44)
                .background(Color(.surfaceFill), in: .capsule)
        }
        .buttonStyle(.pressable)
        .frame(maxWidth: .infinity)
        .padding(.top, 34)
    }

    /// Slides to a race card, and brings the cards back into view.
    private func show(_ weekend: RaceWeekend) {
        withAnimation(reduceMotion ? nil : Theme.spring) {
            selectedID = weekend.id
            position.scrollTo(edge: .top)
        }
    }
}

/// Brings the live bar in at the moment the tab bar gets small for it, so both are one movement. It goes when
/// the page is back near its top, where the race cards already show what is live.
private struct LiveBarOnScroll: ViewModifier {
    @State private var swipe = Swipe()
    @Environment(AppModel.self) private var app

    /// Not observed, because it changes on every frame.
    private final class Swipe {
        var y: CGFloat = 0
        /// The highest place of the page during this swipe. `nil` when nothing moves.
        var top: CGFloat?
    }

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top
            } action: { old, y in
                swipe.y = y
                if let top = swipe.top {
                    swipe.top = min(top, max(0, y))
                    if y - top >= TabBarOpener.shrinkDistance { return show(true) }
                }
                if y < TabBarOpener.nearTop, y < old { show(false) }
            }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { swipe.top = max(0, swipe.y) }
                guard phase == .idle else { return }
                swipe.top = nil
                if swipe.y < TabBarOpener.nearTop { show(false) }
            }
    }

    private func show(_ isShown: Bool) {
        if app.shell.isTodayScrolled != isShown { app.shell.isTodayScrolled = isShown }
    }
}

#if DEBUG
#Preview("Race day, light") { PreviewApp() }
#Preview("Race day, dark") { PreviewApp().preferredColorScheme(.dark) }
#Preview("Quiet day, light") { PreviewApp(now: FixedDateProvider.quietDate) }
#Preview("Quiet day, dark") { PreviewApp(now: FixedDateProvider.quietDate).preferredColorScheme(.dark) }
#Preview("Results hidden") { PreviewApp { $0.privacy.isHiding = true } }
#Preview("One series") { PreviewApp { app in Series.allCases.dropFirst().forEach { app.settings.setFollowing($0, false) } } }
#Preview("Largest text") { PreviewApp().dynamicTypeSize(.accessibility5) }
#Preview("Edit Home") { EditHomeView().loadedPreview() }
#endif
