//
//  RaceView.swift
//  Staccata
//

import SwiftUI

/// A race weekend before it starts: when, where to watch, the weather and every session.
struct RaceView: View {
    let weekend: RaceWeekend
    @Environment(AppModel.self) private var app

    private var detail: RaceDetail? { app.library.detail(for: weekend.id) }

    /// Some drawings sit low in their picture. Those move up, and so does the text under them.
    private var isLowDrawing: Bool {
        let top = app.library.path(forImage: weekend.circuitImage).map(\.y).min() ?? 0
        return top > 0.28
    }

    /// The Glen is wide and flat, and looks squeezed in without more space above and below.
    private var trackMargin: CGFloat { weekend.circuitImage == "circuit-glen" ? 14 : 0 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                MarkHeader(series: weekend.series, line: weekend.series.label, title: weekend.title, place: weekend.place)
                    .zIndex(1)
                if weekend.circuitImage != nil {
                    TrackIntro(weekend: weekend, dimsTrack: true, bottomTuck: isLowDrawing ? 34 : 10, bottomMargin: trackMargin) {
                        CircuitHero(name: weekend.circuitImage, series: weekend.series)
                    }
                    .padding(.top, trackMargin - app.library.headerOverlap(forImage: weekend.circuitImage, preferred: isLowDrawing ? 85 : 73))
                } else {
                    CircuitHero(name: nil, series: weekend.series).padding(.vertical, 24)
                }
                TimelineView(.everyMinute) { _ in
                    StartTimes(weekend: weekend, now: app.now)
                }
                if weekend.raceStart > app.now {
                    ReminderButtons(weekend: weekend)
                        .padding(.top, 22)
                }
                if let watch = weekend.watch {
                    WatchRow(link: watch).padding(.top, weekend.raceStart > app.now ? 10 : 18)
                }
                if let weather = detail?.weather {
                    SectionHeading(title: "Weather for the race", top: 28)
                    WeatherCard(weather: weather)
                }
                SectionHeading(title: "Sessions", top: 28)
                SessionsCard(entries: weekend.entries, now: app.now)
                if let facts = detail?.facts, !facts.isEmpty {
                    SectionHeading(title: "The circuit", top: 28)
                    FactCards(facts: facts)
                }
                if let points = detail?.watch, !points.isEmpty {
                    SectionHeading(title: "Who to watch", top: 28)
                    WhoToWatchCard(points: points, series: weekend.series)
                }
            }
            .padding(.bottom, 24)
            .pageBackground()
        }
        .tabBarExpandsAtTop()
        .background(Color(.appBackground))
        .scrolledTitle(weekend.shortTitle, subtitle: scrolledSubtitle)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                RaceShareLink(title: weekend.title, url: weekend.watch?.url)
            }
        }
    }

    private var scrolledSubtitle: String {
        if weekend.raceEnd <= app.now { return "Finished" }
        if weekend.raceStart <= app.now { return "On now" }
        return "In \(RaceTime.countdown(from: app.now, to: weekend.raceStart))"
    }
}

/// The page header of races and results: a mark and one line, the title, and the place.
struct MarkHeader: View {
    let series: Series
    let line: String
    let title: String
    var place: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                SeriesMark(series: series, size: 11)
                Text(line)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
            }
            Text(title)
                .font(.largeTitle.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 4)
            if let place {
                Text(place)
                    .font(.body)
                    .foregroundStyle(Color(.inkSecondary))
                    .padding(.top, 2)
            }
        }
        .padding(.horizontal, Theme.textMargin)
        .padding(.top, 4)
    }
}

private struct StartTimes: View {
    let weekend: RaceWeekend
    let now: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .bottom))
        layout {
            VStack(alignment: .leading, spacing: 0) {
                HeroText(RaceTime.time(weekend.raceStart))
                    .foregroundStyle(Color(.ink))
                Text(RaceTime.fullDay(weekend.raceStart))
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
            }
            .accessibilityElement(children: .combine)
            if !typeSize.isAccessibilitySize { Spacer() }
            VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 1) {
                if weekend.raceStart > now {
                    Text("Starts in")
                        .font(.subheadline)
                        .foregroundStyle(Color(.inkSecondary))
                    status(RaceTime.countdown(from: now, to: weekend.raceStart))
                } else {
                    status(weekend.raceEnd <= now ? "Finished" : "On now")
                }
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, Theme.textMargin)
    }

    private func status(_ text: String) -> some View {
        Text(text)
            .font(.title3.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(Color(.ink))
    }
}

// MARK: - Reminder and calendar

private struct ReminderButtons: View {
    let weekend: RaceWeekend
    @State private var isRefused = false
    @State private var showsEditor = false
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    private var hasReminder: Bool { app.reminders.weekends.contains(weekend.id) }
    private var isInCalendar: Bool { app.reminders.calendar.contains(weekend.id) }

    var body: some View {
        HStack(spacing: 10) {
            Button {
                Task {
                    if hasReminder {
                        app.reminders.removeReminder(for: weekend)
                    } else {
                        isRefused = await !app.reminders.setReminder(for: weekend)
                    }
                    await app.syncRaceStarts()
                }
            } label: {
                MainButtonLabel(
                    title: hasReminder ? "Reminder Set" : "Remind Me",
                    systemImage: "bell",
                    isDone: hasReminder
                )
            }
            .accessibilityHint(hasReminder ? "Removes the reminder" : "15 minutes before the start")

            Button {
                showsEditor = true
            } label: {
                Image(systemName: isInCalendar ? "checkmark" : "calendar")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                    .dynamicTypeSize(...DynamicTypeSize.large)
                    .frame(width: 54, height: 54)
                    .cardBackground(in: Circle())
            }
            .accessibilityLabel(isInCalendar ? "Added to Calendar" : "Add to Calendar")
        }
        .buttonStyle(.pressable)
        .padding(.horizontal, Theme.margin)
        .sensoryFeedback(.success, trigger: hasReminder) { _, isSet in isSet }
        .sensoryFeedback(.success, trigger: isInCalendar) { _, isAdded in isAdded }
        .alert("Notifications Are Off", isPresented: $isRefused) {
            Button("Settings") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Turn them on in Settings to get a reminder before the race.")
        }
        .sheet(isPresented: $showsEditor) {
            CalendarEditor(weekend: weekend) { app.reminders.markInCalendar(weekend.id) }
                .ignoresSafeArea()
        }
    }
}

// MARK: - Cards

private struct SessionsCard: View {
    let entries: [SessionEntry]
    let now: Date

    var body: some View {
        VStack(spacing: 0) {
            ForEach(entries) { entry in
                if entry != entries.first { Hairline() }
                SplitRow {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.label)
                            .font(.headline)
                            .foregroundStyle(Color(.ink))
                        Text(RaceTime.fullDay(entry.time))
                            .font(.subheadline)
                            .foregroundStyle(Color(.inkSecondary))
                    }
                } trailing: {
                    Text(RaceTime.time(entry.time))
                        .font(.body.weight(entry.isRace ? .semibold : .medium))
                        .monospacedDigit()
                        .foregroundStyle(entry.time <= now ? Color(.inkSecondary) : Color(.ink))
                }
                .padding(.vertical, 6)
                .frame(minHeight: 61.5)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 18)
        .cardBackground(radius: 30)
        .padding(.horizontal, Theme.margin)
    }
}

private struct FactCards: View {
    let facts: [RaceFact]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 10))
            : AnyLayout(HStackLayout(spacing: 10))
        layout {
            ForEach(facts, id: \.self) { fact in
                VStack(spacing: 2) {
                    Text(fact.value)
                        .font(.title2.bold())
                        .foregroundStyle(Color(.ink))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(fact.label)
                        .font(.footnote)
                        .foregroundStyle(Color(.inkSecondary))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, minHeight: 76)
                .cardBackground(radius: 24)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(fact.label), \(fact.value)")
            }
        }
        .padding(.horizontal, Theme.margin)
    }
}

private struct WhoToWatchCard: View {
    let points: [WatchFor]
    let series: Series

    var body: some View {
        VStack(spacing: 0) {
            ForEach(points, id: \.self) { point in
                if point != points.first { Hairline().padding(.leading, 58) }
                HStack(spacing: 14) {
                    Image(systemName: point.icon)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(series.onColor)
                        .dynamicTypeSize(...DynamicTypeSize.large)
                        .frame(width: 44, height: 44)
                        .background(series.color, in: .circle)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(point.title)
                            .font(.headline)
                            .foregroundStyle(Color(.ink))
                        Text(point.detail)
                            .font(.subheadline)
                            .foregroundStyle(Color(.inkSecondary))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 14)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 4)
        .cardBackground(radius: 30)
        .padding(.horizontal, Theme.margin)
    }
}

#if DEBUG
private let glen = Route.race(weekendID: "imsa-2026-watkins-glen")

#Preview("With weather, light") { PreviewApp(route: glen) }
#Preview("With weather, dark") { PreviewApp(route: glen).preferredColorScheme(.dark) }
#Preview("No weather") { PreviewApp(route: .race(weekendID: "f1-2026-britain")) }
#Preview("No picture") { PreviewApp(route: .race(weekendID: "indycar-2026-mid-ohio")) }
#Preview("Largest text") { PreviewApp(route: glen).dynamicTypeSize(.accessibility5) }
#endif
