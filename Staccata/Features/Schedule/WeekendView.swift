//
//  WeekendView.swift
//  Staccata
//

import SwiftUI

/// Every session of one weekend, across the series, a day at a time.
struct WeekendView: View {
    /// The Monday before it.
    let week: Date
    @State private var chosenDay: Date?
    @State private var width: CGFloat = 402
    @Environment(AppModel.self) private var app

    private struct Entry: Identifiable {
        let weekend: RaceWeekend
        let session: RaceSession
        /// `nil` when it is not known.
        let end: Date?

        var id: String { session.id }
        var isMain: Bool { session.id == weekend.race?.id }
        /// An hour stands in for an end that was not published.
        var visibleEnd: Date { end ?? session.start.addingTimeInterval(3600) }
    }

    private var races: [RaceWeekend] {
        RaceWeek.all(app.weekends).first { $0.id == week }?.races ?? []
    }

    private var entries: [Entry] {
        let entries = races.flatMap { weekend in
            weekend.sessions.map { session in
                let isMain = session.id == weekend.race?.id
                return Entry(weekend: weekend, session: session, end: isMain ? (weekend.raceEndIsKnown ? weekend.raceEnd : nil) : session.end)
            }
        }
        // By time. At the same moment the races keep their order.
        return entries.enumerated()
            .sorted { ($0.element.session.start, $0.offset) < ($1.element.session.start, $1.offset) }
            .map(\.element)
    }

    private func entries(on day: Date) -> [Entry] {
        let next = RaceTime.adding(days: 1, to: day)
        return entries.filter { $0.session.start < next && $0.visibleEnd > day }
    }

    /// The days with sessions.
    private var days: [Date] {
        guard let first = entries.first?.session.start, let last = entries.map(\.visibleEnd).max() else { return [] }
        let count = RaceTime.days(from: first, to: last)
        return (0...max(0, count)).map { RaceTime.adding(days: $0, to: RaceTime.startOfDay(first)) }.filter { !entries(on: $0).isEmpty }
    }

    /// Today while the weekend is on, otherwise the day with the most races.
    private var day: Date {
        if let chosenDay { return chosenDay }
        let today = RaceTime.startOfDay(app.now)
        return days.contains(today) ? today : RaceWeek(id: week, races: races).mainDay
    }

    var body: some View {
        let entries = entries(on: day)
        let dayRaces = races.filter { race in entries.contains { $0.isMain && $0.weekend == race } }
        PanelPage(title: title(entries: entries, raceCount: entries.count { $0.session.kind == .race }), half: 500) {
            scene
        } buttons: {
            RaceShareLink(title: "Races on \(RaceTime.monthDay(day))", url: nil, label: "Share this weekend")
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                if days.count > 1 {
                    SegmentBar(
                        segments: days.map { ($0, RaceTime.shortWeekday($0)) },
                        selection: Binding(get: { day }, set: { chosenDay = $0 })
                    )
                    .padding(.horizontal, Theme.margin)
                    .padding(.top, 16)
                    .padding(.bottom, 8)
                }
                VStack(spacing: 0) {
                    ForEach(entries) { entry in
                        Button { open(entry) } label: {
                            row(entry, showsLine: entry.id != entries.first?.id).contentShape(Rectangle())
                        }
                        .buttonStyle(.pressable)
                    }
                }
                .padding(.horizontal, Theme.textMargin)
                if dayRaces.count > 1 {
                    SectionHeading(title: "By the hour", top: 24)
                    DayCard(
                        races: dayRaces, day: day, now: app.now, width: max(0, min(width, 500) - 2 * Theme.margin),
                        onPanel: true, hint: "Opens the race"
                    ) { app.open($0) }
                        .padding(.horizontal, Theme.margin)
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        }
    }

    private func title(entries: [Entry], raceCount: Int) -> PanelTitle {
        let live = entries.count { $0.isMain && app.isLive($0.weekend) }
        let isPast = entries.allSatisfy { $0.visibleEnd <= app.now }
        let count = raceCount > 0 ? raceCount : entries.count
        let noun = raceCount > 0 ? "race" : "session"
        return PanelTitle(
            title: RaceTime.weekday(day), subtitle: RaceTime.monthDay(day),
            value: "\(count) \(noun)\(count == 1 ? "" : "s")",
            valueDetail: RaceTime.isSameDay(day, app.now) && live > 0 ? "\(live) on now" : isPast ? "done" : "on track"
        )
    }

    private func open(_ entry: Entry) {
        if entry.isMain { app.open(entry.weekend) } else { app.shell.push(.race(weekendID: entry.weekend.id)) }
    }

    private func row(_ entry: Entry, showsLine: Bool) -> some View {
        let label = entry.weekend.label(for: entry.session)
        let live = entry.isMain && app.isLive(entry.weekend) ? app.live.snapshot(entry.weekend.id) : nil
        var detail = label, value: String, valueDetail: String?
        if let live {
            detail = "\(label), live now"
            value = live.progressValue
            valueDetail = live.progressRest
        } else if entry.visibleEnd <= app.now {
            value = "Done"
        } else if !RaceTime.isSameDay(entry.session.start, day), let end = entry.end {
            // Began the day before.
            value = RaceTime.shortTime(end)
            valueDetail = "finish"
        } else {
            if entry.isMain, let watch = entry.weekend.watch { detail = "\(label), on \(watch.name)" }
            value = RaceTime.shortTime(entry.session.start)
            valueDetail = entry.end.map { "to \(RaceTime.clock($0, near: entry.session.start))" } ?? "start"
        }
        return ListRow(name: entry.weekend.spokenName, detail: detail, value: value, valueDetail: valueDetail, showsLine: showsLine) {
            SmallHelmet(series: entry.weekend.series)
        }
    }

    /// One track as large as on its own page, or all of them together.
    @ViewBuilder
    private var scene: some View {
        let label = "The tracks of \(races.map(\.spokenName).joined(separator: ", "))"
        if let race = races.first, races.count == 1 {
            TrackScene(weekend: race, label: "Track, \(race.venueShort ?? race.title)")
        } else {
            VStack(spacing: 8) {
                ForEach(Array(stride(from: 0, to: races.count, by: 2)), id: \.self) { start in
                    HStack(spacing: 14) {
                        ForEach(races[start..<min(start + 2, races.count)]) { race in
                            CircuitPicture(name: race.circuitImage, series: race.series, width: races.count > 4 ? 120 : 172)
                        }
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
        }
    }
}

#if DEBUG
private let thisWeek = Route.weekend(RaceWeek.monday(of: FixedDateProvider.defaultDate))

#Preview("This weekend, light") { PreviewApp(tab: .schedule, route: thisWeek) }
#Preview("This weekend, dark") { PreviewApp(tab: .schedule, route: thisWeek).preferredColorScheme(.dark) }
#Preview("Largest text") { PreviewApp(tab: .schedule, route: thisWeek).dynamicTypeSize(.accessibility5) }
#endif
