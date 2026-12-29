//
//  TodayView.swift
//  Staccata
//

import SwiftUI

extension AppModel {
    /// Races that run at some point today, with live lap races first.
    var todaysRaces: [RaceWeekend] { weekends.today(live: liveWeekends, now: now) }

    var isRaceDay: Bool { todaysRaces.contains { $0.raceEnd > now } }

    /// The races of today, or the next one on a quiet day.
    var todayCards: [RaceWeekend] {
        let races = todaysRaces
        guard isRaceDay else { return weekends.first { $0.raceStart > now }.map { [$0] } ?? [] }
        // One that is over never comes before one that is still to come.
        return races.filter { $0.raceEnd > now } + races.filter { $0.raceEnd <= now }
    }
}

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
    @Environment(Opening.self) private var opening: Opening?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var now: Date { app.now }

    private var todaysRaces: [RaceWeekend] { app.todaysRaces }
    private var isRaceDay: Bool { app.isRaceDay }
    private var cards: [RaceWeekend] { app.todayCards }

    private var selected: RaceWeekend? { cards.first { $0.id == selectedID } ?? cards.first }

    /// The next two days after today that have races.
    private var nextDays: [ComingDay] {
        // On a quiet day the next race is already at the top.
        let races = app.weekends.filter { isRaceDay || $0 != cards.first }
        return Array(races.comingDays(after: now).prefix(2))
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
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { opening?.bottom = $0 }
        .scrollPosition($position)
        .tabBarExpandsAtTop()
        .pageHeader("Your \(RaceTime.weekday(now))") { ProfileButton() }
        .background(Color(.appBackground))
        .sensoryFeedback(.selection, trigger: selectedID)
        .sheet(isPresented: $showsEditor) { EditHomeView() }
        // The series that was moved up is the first card.
        .onChange(of: app.settings.seriesOrder) { selectedID = nil }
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
                CardRow(items: cards, width: width, selection: $selectedID) { weekend in
                    // The opening grows into the first card, when that is the first thing on the page.
                    let isFirst = weekend.id == cards.first?.id && app.settings.homeSections.first == .raceCards
                    RaceCard(weekend: weekend).environment(\.openingCard, isFirst && opening?.isFirst == false ? opening : nil)
                }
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
