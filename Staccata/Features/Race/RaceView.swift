//
//  RaceView.swift
//  Staccata
//

import SwiftUI

/// A race weekend before it starts: when, the weather, every session and the circuit.
struct RaceView: View {
    let weekend: RaceWeekend
    @State private var isRefused = false
    @State private var showsEditor = false
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    private var detail: RaceDetail? { app.library.detail(for: weekend.id) }
    private var isUpcoming: Bool { weekend.raceStart > app.now }
    private var hasReminder: Bool { app.reminders.weekends.contains(weekend.id) }
    private var isInCalendar: Bool { app.reminders.calendar.contains(weekend.id) }

    /// The weather in words, or that there is a sprint. Otherwise nothing.
    private var note: RaceNote? {
        if let note = app.todayRace(weekend).note { return note }
        guard isUpcoming, let sprint = weekend.sessions.first(where: { $0.kind == .sprint }) else { return nil }
        return RaceNote(
            title: "It is a sprint weekend",
            detail: "There is a short race on \(RaceTime.weekday(sprint.start)) too, and it also gives points."
        )
    }

    var body: some View {
        // Counts down to the start while the page is open.
        TimelineView(.everyMinute) { _ in page }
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

    private var page: some View {
        PanelPage(title: app.todayRace(weekend).title, half: 496) {
            TrackScene(weekend: weekend, showsCars: false, label: "Track, \(weekend.venueShort ?? weekend.title)")
        } buttons: {
            if isUpcoming { bellMenu }
            RaceShareLink(title: weekend.title, url: weekend.watch?.url)
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                if let note { NoteCard(note: note, onPanel: true).padding(.top, 16) }
                if isUpcoming {
                    Button(action: toggleReminder) {
                        MainButtonLabel(
                            title: hasReminder ? "Reminder Set" : "Remind Me", systemImage: "bell", isDone: hasReminder
                        )
                    }
                    .buttonStyle(.pressable)
                    .accessibilityHint(hasReminder ? "Removes the reminder" : "15 minutes before the start")
                    .padding(.horizontal, Theme.margin)
                    .padding(.top, 14)
                }
                if isUpcoming, let weather = detail?.weather {
                    SectionHeading(title: "Weather", bottom: 0)
                    WeatherSection(weather: weather, raceStart: weekend.raceStart)
                }
                SectionHeading(title: "This weekend", bottom: 2)
                SessionRows(entries: weekend.entries, now: app.now)
                if let facts = detail?.facts, !facts.isEmpty {
                    SectionHeading(title: "The circuit")
                    FactGrid(facts: facts.map { SmallFact(symbol: $0.symbol, label: $0.label, value: $0.value) })
                }
                if let points = detail?.watch, !points.isEmpty {
                    SectionHeading(title: "Who to watch", bottom: 2)
                    VStack(spacing: 0) {
                        ForEach(points, id: \.self) { point in
                            ListRow(name: point.title, detail: point.detail, showsLine: point != points.first) {
                                RowSymbol(name: point.icon)
                            }
                        }
                    }
                    .padding(.horizontal, Theme.textMargin)
                }
                if let watch = weekend.watch {
                    WatchButton(link: watch, isMain: false).padding(.top, 28)
                }
            }
        }
    }

    private var bellMenu: some View {
        Menu {
            Button(hasReminder ? "Remove Reminder" : "Remind Me", systemImage: hasReminder ? "bell.slash" : "bell", action: toggleReminder)
            Button(isInCalendar ? "Added to Calendar" : "Add to Calendar", systemImage: isInCalendar ? "checkmark" : "calendar") {
                showsEditor = true
            }
        } label: {
            Image(systemName: hasReminder ? "bell.fill" : "bell")
                .fontWeight(.semibold)
                .foregroundStyle(Color(.ink))
        }
        .accessibilityLabel("Reminder and calendar")
    }

    private func toggleReminder() {
        Task {
            if hasReminder {
                app.reminders.removeReminder(for: weekend)
            } else {
                isRefused = await !app.reminders.setReminder(for: weekend)
            }
            await app.syncRaceStarts()
        }
    }
}

/// Every session of a weekend. What is over says so.
private struct SessionRows: View {
    let entries: [SessionEntry]
    let now: Date

    var body: some View {
        VStack(spacing: 0) {
            ForEach(entries) { entry in
                ListRow(
                    name: entry.label, detail: RaceTime.fullDay(entry.time),
                    value: entry.time <= now ? "Done" : RaceTime.shortTime(entry.time), showsLine: entry != entries.first
                )
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }
}

#if DEBUG
private let glen = Route.race(weekendID: "imsa-2026-watkins-glen")

#Preview("With weather, light") { PreviewApp(route: glen) }
#Preview("With weather, dark") { PreviewApp(route: glen).preferredColorScheme(.dark) }
#Preview("No weather") { PreviewApp(route: .race(weekendID: "f1-2026-britain")) }
#Preview("Largest text") { PreviewApp(route: glen).dynamicTypeSize(.accessibility5) }
#endif
