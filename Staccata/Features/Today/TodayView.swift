//
//  TodayView.swift
//  Staccata
//

import SwiftUI

/// The first tab. The race of the day with its big track, the other races today, and what comes next.
struct TodayView: View {
    /// The race at the top. `nil` until one is chosen, which means the first.
    @State private var selectedID: String?
    @State private var scroll = TodayScroll()
    @State private var position = ScrollPosition(edge: .top)
    /// Measured, because both grow with the text.
    @State private var infoHeight: CGFloat = 76
    @State private var timelineHeight: CGFloat = 197
    @ScaledMetric(relativeTo: .title) private var rowHeight = 34.0
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let barHeight: CGFloat = 44
    /// Between the end of the timeline and the tab bar.
    private static let clearance: CGFloat = 13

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

    /// The chosen race, or the next one on a quiet day.
    private var hero: RaceWeekend? {
        guard isRaceDay else { return app.weekends.first { $0.raceStart > now } }
        return todaysRaces.first { $0.id == selectedID } ?? todaysRaces.first
    }

    /// The next two days after today that have races.
    private var nextDays: [ComingUp.Day] {
        let tomorrow = RaceTime.adding(days: 1, to: RaceTime.startOfDay(now))
        // On a quiet day the next race is already at the top.
        let races = app.weekends.filter { $0.raceStart >= tomorrow && (isRaceDay || $0 != hero) }
        let days = Dictionary(grouping: races) { RaceTime.startOfDay($0.raceStart) }
        return days.keys.sorted().prefix(2).map { ComingUp.Day(date: $0, races: days[$0] ?? []) }
    }

    /// Two headlines, about the series that race today first.
    private var headlines: [Headline] {
        let series = todaysRaces.map(\.series)
        let ranked = app.headlines.enumerated().sorted { a, b in
            let ranks = [a, b].map { series.firstIndex(of: $0.element.series) ?? series.count }
            return (ranks[0], a.offset) < (ranks[1], b.offset)
        }
        return ranked.prefix(2).map(\.element)
    }

    /// Races from the last seven days.
    private var missed: [RaceWeekend] {
        let weekAgo = RaceTime.adding(days: -7, to: now)
        return app.weekends.filter { $0.raceEnd <= now && $0.raceEnd > weekAgo }
            .sorted { a, b in
                (RaceTime.startOfDay(b.raceEnd), a.raceEnd, Self.rank(a)) < (RaceTime.startOfDay(a.raceEnd), b.raceEnd, Self.rank(b))
            }
    }

    private static func rank(_ weekend: RaceWeekend) -> Int { Series.markOrder.firstIndex(of: weekend.series) ?? 0 }

    var body: some View {
        GeometryReader { proxy in
            let layout = layout(in: proxy)
            page(layout)
                .overlay {
                    if let hero, !typeSize.isAccessibilitySize {
                        docked(hero, layout)
                            .frame(width: layout.width)
                            .frame(maxWidth: .infinity)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    ProfileButton()
                        // Buttons in a bar do not grow with the text.
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .scenePadding(.trailing)
                }
        }
        .background(Color(.appBackground).ignoresSafeArea())
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .sensoryFeedback(.selection, trigger: selectedID)
        .onChange(of: todaysRaces.map(\.id)) { _, ids in
            if let selectedID, !ids.contains(selectedID) { self.selectedID = nil }
        }
    }

    private func select(_ weekend: RaceWeekend, _ layout: Layout) {
        let old = height(of: hero, layout), new = height(of: weekend, layout)
        guard old != new, scroll.y > layout.rowsTop + 2 * rowHeight - layout.safeTop else {
            withAnimation(.easeOut(duration: reduceMotion ? 0.2 : 0.28)) { selectedID = weekend.id }
            return
        }
        // Further down the page, the timeline stays under the finger when the track above it is lower or higher.
        // Both change at once, because the page and the scroll position do not animate in step.
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            selectedID = weekend.id
            position.scrollTo(y: max(0, scroll.y + new - old))
        }
    }

    private func height(of weekend: RaceWeekend?, _ layout: Layout) -> CGFloat {
        guard let weekend else { return 0 }
        return layout.picture(TodayTrackImage(weekend, library: app.library)).height
    }

    // MARK: Places

    /// Where everything rests, measured from the top of the screen.
    private struct Layout {
        let width: CGFloat
        let safeTop: CGFloat
        let rowsTop: CGFloat
        let rowHeight: CGFloat
        let trackTop: CGFloat
        let trackHeight: CGFloat

        func picture(_ track: TodayTrackImage?) -> HeroPicture {
            HeroPicture(track: track, height: trackHeight, maxWidth: width - 46)
        }

        func dock(_ picture: HeroPicture) -> HeroDock {
            HeroDock(
                safeTop: safeTop, centerX: width / 2, trackSize: picture.box.size,
                trackTop: trackTop + picture.margin, timelineTop: trackTop + picture.height + 11, rowsTop: rowsTop, rowHeight: rowHeight,
                staysOffEdge: true
            )
        }
    }

    private func layout(in proxy: GeometryProxy) -> Layout {
        let safeTop = proxy.safeAreaInsets.top
        let rowsTop = safeTop + 4 + infoHeight
        let trackTop = rowsTop + 3 * rowHeight - 1
        // The tab bar starts where the safe area ends.
        let room = safeTop + proxy.size.height - Self.clearance - timelineHeight - 11 - trackTop
        return Layout(
            width: min(proxy.size.width, 500), safeTop: safeTop, rowsTop: rowsTop, rowHeight: rowHeight,
            trackTop: trackTop,
            // With large text the page is long anyway, so the track keeps its full size.
            trackHeight: typeSize.isAccessibilitySize ? 330 : min(340, max(240, room))
        )
    }

    // MARK: Parts

    private func page(_ layout: Layout) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if let hero { top(hero, layout) }
                if isRaceDay {
                    TodayTimeline(races: todaysRaces, now: now, width: layout.width, selectedID: hero?.id) { select($0, layout) }
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { timelineHeight = $0 }
                } else if !missed.isEmpty {
                    SectionHeading(title: "What you missed", top: 0)
                    MissedCard(races: missed)
                }
                if !nextDays.isEmpty {
                    SectionHeading(title: "Coming up", actionTitle: "See Schedule", actionWeight: .regular, top: 24) {
                        app.shell.showSchedule()
                    }
                    ComingUp(days: nextDays, now: now)
                }
                if let story = app.library.news?.lead {
                    SectionHeading(title: "Worth reading", actionTitle: "All News", actionWeight: .regular, top: 36) {
                        app.shell.select(.news)
                    }
                    WorthReading(lead: story, headlines: headlines)
                }
            }
            // The bar takes up space in the scroll view, but the page starts beside it.
            .padding(.top, 4 - Self.barHeight)
            .padding(.bottom, 24)
            .pageBackground()
        }
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top
        } action: { _, y in
            scroll.update(y)
            // Only a real change should update the bars.
            let isPast = y > AppShell.liveBarStart
            if app.shell.isTodayScrolled != isPast { app.shell.isTodayScrolled = isPast }
        }
        // Only here for the system's soft edge. The bar itself is above the page, so it stays sharp.
        .safeAreaBar(edge: .top, spacing: 0) {
            Color.clear.frame(height: Self.barHeight).allowsHitTesting(false)
        }
        .scrollPosition($position)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .scrollEdgeEffectHidden(scroll.isAtRest, for: .top)
    }

    /// The name, the rows and the place of the track.
    private func top(_ weekend: RaceWeekend, _ layout: Layout) -> some View {
        let isLarge = typeSize.isAccessibilitySize
        let picture = layout.picture(TodayTrackImage(weekend, library: app.library))
        return ZStack(alignment: .top) {
            VStack(spacing: 0) {
                TodayHeader(
                    weekend: weekend, rowHeight: rowHeight, dock: isLarge ? nil : layout.dock(picture),
                    scroll: scroll, onMeasure: { infoHeight = $0 }
                )
                Button {
                    app.open(weekend)
                } label: {
                    Group {
                        // The track itself is drawn on top of the page, so it can stay behind when the page scrolls.
                        if isLarge { HeroTrack(weekend: weekend, layout: picture).padding(.top, picture.margin) } else { Color.clear }
                    }
                    .frame(width: picture.box.width, height: picture.height, alignment: .top)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Track, \(weekend.venueShort ?? weekend.title)")
                .accessibilityHint(app.todayRace(weekend).hint)
                .padding(.top, isLarge ? 12 : -1)
            }
            .id(weekend.id)
            .transition(.raceSwitch)
        }
        .padding(.bottom, isLarge ? 28 : 11)
    }

    /// The small bar, and the track that ends up in it. Touches on the track go through to the page.
    private func docked(_ weekend: RaceWeekend, _ layout: Layout) -> some View {
        let picture = layout.picture(TodayTrackImage(weekend, library: app.library))
        let dock = layout.dock(picture)
        return ZStack(alignment: .topLeading) {
            TodayBar(weekend: weekend, dock: dock, scroll: scroll, maxWidth: layout.width - 2 * Theme.margin - 52)
                .padding(.leading, Theme.margin)
                .zIndex(1)
            HeroTrack(weekend: weekend, layout: picture)
                .modifier(HeroPlacement(dock: dock, scroll: scroll))
                .allowsHitTesting(false)
                .id(weekend.id)
                .transition(.raceSwitch)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - What you missed

private struct MissedCard: View {
    let races: [RaceWeekend]
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            ForEach(races) { weekend in
                Button {
                    if let result = app.library.result(forWeekend: weekend.id) {
                        app.shell.push(.result(id: result.id))
                    } else {
                        app.shell.showRaces()
                    }
                } label: {
                    HStack(spacing: 13) {
                        SeriesMark(series: weekend.series, size: 12)
                        SplitRow {
                            Text(weekend.title)
                                .font(.headline)
                                .foregroundStyle(Color(.ink))
                                .multilineTextAlignment(.leading)
                        } trailing: {
                            Text("See Result")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Color(.brandAccent))
                        }
                        Chevron()
                    }
                    .frame(minHeight: 64)
                    .overlay(alignment: .top) {
                        if weekend != races.first { Hairline().padding(.leading, 25) }
                    }
                }
                .buttonStyle(.pressable)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 6)
        .cardBackground(radius: 30)
        .padding(.horizontal, Theme.margin)
    }
}

#if DEBUG
#Preview("Race day, light") { PreviewApp() }
#Preview("Race day, dark") { PreviewApp().preferredColorScheme(.dark) }
#Preview("Quiet day, light") { PreviewApp(now: FixedDateProvider.quietDate) }
#Preview("Quiet day, dark") { PreviewApp(now: FixedDateProvider.quietDate).preferredColorScheme(.dark) }
#Preview("Results hidden") { PreviewApp { $0.privacy.isHiding = true } }
#Preview("Largest text") { PreviewApp().dynamicTypeSize(.accessibility5) }
#endif
