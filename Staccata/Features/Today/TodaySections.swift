//
//  TodaySections.swift
//  Staccata
//

import SwiftUI

// MARK: - Race card

/// A race of today: its track, and the three things to know about it now. The whole card opens the race.
struct RaceCard: View {
    let weekend: RaceWeekend
    @Environment(AppModel.self) private var app

    var body: some View {
        let key = weekend.trackKey(in: "today")
        // Counts down to the start while the page is open.
        TimelineView(.everyMinute) { _ in
            let race = app.todayRace(weekend)
            Button {
                app.open(weekend, from: key)
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Chip(text: race.chip, isLive: race.live != nil)
                    PanelTitleView(title: race.title, size: 40, valueFont: .title2.bold())
                        .padding(.top, 5)
                    GeometryReader { proxy in
                        HeroTrack(
                            circuit: weekend.circuitImage, series: weekend.series,
                            height: 260, maxWidth: proxy.size.width, weekend: weekend, big: 22, small: 9, trackKey: key
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .frame(height: 316)
                    ForEach(Array(race.rows.enumerated()), id: \.offset) { index, row in
                        ListRow(
                            name: row.name, value: row.value, showsLine: index > 0,
                            isHidden: race.hidesOrder && row.position != nil, spoken: row.spoken
                        ) {
                            if let position = row.position {
                                PositionBall(position: position)
                            } else {
                                RowSymbol(name: row.symbol)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, minHeight: 588, alignment: .top)
                .cardBackground(radius: 34)
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(spokenText(race))
            .accessibilityHint(race.hint)
        }
    }

    private func spokenText(_ race: TodayRace) -> String {
        let value = race.title.spokenValue ?? [race.title.value, race.title.valueDetail].compactMap(\.self).joined(separator: " ")
        return (["\(race.name), \(race.chip.capitalized), \(value)"] + race.rows.map(\.spoken)).joined(separator: ". ")
    }
}

/// The symbol at the left of a row, as large as a position.
struct RowSymbol: View {
    let name: String

    var body: some View {
        Image(systemName: name)
            .font(.title3.weight(.medium))
            .foregroundStyle(Color(.ink))
            .frame(minWidth: 28)
            .accessibilityHidden(true)
    }
}

// MARK: - Coming up

/// A day with races: its name, the tracks, and a row per race.
struct ComingDay: Identifiable {
    let date: Date
    let races: [RaceWeekend]

    var id: Date { date }

    func name(now: Date) -> String {
        let weekday = RaceTime.weekday(date)
        return switch RaceTime.days(from: now, to: date) {
        case 7: "Next \(weekday)"
        case 14: "The \(weekday) after"
        default: weekday
        }
    }
}

struct ComingDayCard: View {
    let day: ComingDay
    @Environment(AppModel.self) private var app

    var body: some View {
        let place = "coming-\(day.date.timeIntervalSince1970)"
        VStack(alignment: .leading, spacing: 0) {
            SplitRow(alignment: .firstTextBaseline) {
                Text(day.name(now: app.now))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(.ink))
            } trailing: {
                Text(RaceTime.monthDay(day.date))
                    .font(.body)
                    .foregroundStyle(Color(.inkSecondary))
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            TrackRow(races: day.races, height: 126, place: place).padding(.vertical, 6)
            ForEach(day.races) { weekend in
                Button {
                    app.open(weekend, from: weekend.trackKey(in: place))
                } label: {
                    ListRow(
                        name: weekend.title, value: RaceTime.shortTime(weekend.raceStart), showsLine: weekend != day.races.first
                    ) {
                        SmallHelmet(series: weekend.series)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityHint("Opens the race")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .cardBackground(radius: 34)
    }
}

// MARK: - Worth reading

/// Staccata's own story or a headline from elsewhere.
enum Story: Identifiable {
    case own(Article)
    case headline(Headline)

    var id: String {
        switch self {
        case .own(let article): article.id
        case .headline(let headline): headline.id.absoluteString
        }
    }
}

struct StoryCard: View {
    let story: Story
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        switch story {
        case .own(let article):
            Button { app.shell.push(.article(id: article.id)) } label: {
                card(title: article.title, source: article.shortByline, image: article.circuitImage)
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens the story")
        case .headline(let headline):
            let source = "\(headline.source), \(headline.spokenWhen(now: app.now))"
            Button { openURL(headline.url) } label: {
                card(title: headline.title, source: source, image: headline.circuitImage)
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(headline.title), \(source), opens \(headline.source)")
            .accessibilityAddTraits(.isLink)
        }
    }

    private func card(title: String, source: String, image: String?) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color(.ink))
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 250, alignment: .leading)
            Text(source)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
            Spacer(minLength: 8)
            if let image {
                TrackPicture(name: image)
                    .frame(maxWidth: 260)
                    .frame(maxWidth: .infinity)
            }
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, minHeight: 318, maxHeight: .infinity, alignment: .topLeading)
        .cardBackground(radius: 34)
    }
}

extension Headline {
    /// "today", "yesterday", "Friday" up to six days back, and "June 21" before that.
    func spokenWhen(now: Date) -> String {
        guard let day = RaceTime.day(from: date) else { return date }
        return switch RaceTime.days(from: day, to: now) {
        case ...0: "today"
        case 1: "yesterday"
        case 2...6: RaceTime.weekday(day)
        default: RaceTime.monthDay(day)
        }
    }
}

// MARK: - What you missed

struct MissedCard: View {
    let races: [RaceWeekend]
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("What you missed")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 6)
            ForEach(races) { weekend in
                Button {
                    if let result = app.library.result(forWeekend: weekend.id) {
                        app.shell.push(.result(id: result.id))
                    } else {
                        app.shell.showRaces()
                    }
                } label: {
                    ListRow(name: weekend.spokenName, value: "See Result", valueColor: Color(.brandAccent), showsLine: weekend != races.first) {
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
        .padding(.horizontal, Theme.margin)
    }
}

// MARK: - Edit Home

/// Puts the parts of Today in another order, removes them or brings them back, and chooses the series.
struct EditHomeView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let sections = app.settings.homeSections
        let removed = HomeSection.allCases.filter { !sections.contains($0) }
        NavigationStack {
            List {
                Section {
                    ForEach(sections) { section in
                        Text(section.title).deleteDisabled(!section.canBeRemoved)
                    }
                    .onMove { app.settings.homeSections.move(fromOffsets: $0, toOffset: $1) }
                    .onDelete { app.settings.homeSections.remove(atOffsets: $0) }
                } header: {
                    header("Sections")
                }
                if !removed.isEmpty {
                    Section {
                        ForEach(removed) { section in
                            Button {
                                withAnimation { app.settings.homeSections.append(section) }
                            } label: {
                                Label(section.title, systemImage: "plus.circle.fill")
                            }
                            .accessibilityLabel("Add \(section.title)")
                        }
                    } header: {
                        header("Removed")
                    }
                }
                Section {
                    ForEach(Series.allCases) { series in SeriesSwitch(series: series) }
                } header: {
                    header("Series")
                } footer: {
                    Text("Home shows only the series you follow.").foregroundStyle(Color(.inkSecondary))
                }
            }
            .foregroundStyle(Color(.ink))
            .listRowBackground(Color(.sheetGroup))
            .environment(\.editMode, .constant(.active))
            .scrollContentBackground(.hidden)
            .background(Color(.sheetBackground))
            .navigationTitle("Edit Home")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: { Image(systemName: "checkmark").fontWeight(.semibold) }
                        .tint(Color(.mainButton))
                        .accessibilityLabel("Done")
                }
            }
        }
    }

    private func header(_ text: String) -> some View {
        Text(text).font(.headline).foregroundStyle(Color(.ink)).textCase(nil)
    }
}

/// Turns a series on or off everywhere. The last one stays on.
struct SeriesSwitch: View {
    let series: Series
    @Environment(AppModel.self) private var app

    var body: some View {
        Toggle(isOn: Binding(
            get: { app.settings.follows(series) },
            set: { isOn in
                app.settings.setFollowing(series, isOn)
                Task { await app.syncRaceStarts() }
            }
        )) {
            HStack(spacing: 12) {
                SmallHelmet(series: series)
                Text(series.label)
            }
        }
        .tint(Color(.brandRed))
        .disabled(app.settings.follows(series) && !app.settings.canTurnOff(series))
    }
}
