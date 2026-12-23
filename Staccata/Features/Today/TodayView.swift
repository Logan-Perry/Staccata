//
//  TodayView.swift
//  Staccata
//

import SwiftUI

/// The first tab. Shows the live race on a race day, and the next race on a quiet day.
struct TodayView: View {
    @Environment(AppModel.self) private var app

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

    private var nextRace: RaceWeekend? { app.weekends.first { $0.raceStart > now } }

    /// The next five weekends after today.
    private var comingUp: [RaceWeekend] {
        let tomorrow = RaceTime.adding(days: 1, to: RaceTime.startOfDay(now))
        return Array(app.weekends.filter { $0.raceStart >= tomorrow }.prefix(5))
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
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // The system shrinks a large title that has a subtitle, so the date is part of the page.
                hero.overlay(alignment: .topLeading) {
                    Text(RaceTime.fullDay(now))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color(.inkSecondary))
                        // It sits right under the system title, which also stops growing.
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        // The same margin the system gives the title, which differs by screen size.
                        .scenePadding(.leading)
                        .offset(y: -13)
                }
                if isRaceDay {
                    SectionHeading(title: "Your \(RaceTime.weekday(now))")
                    TodayTimelineCard(races: todaysRaces, now: now)
                } else if !missed.isEmpty {
                    SectionHeading(title: "What you missed")
                    MissedCard(races: missed)
                }
                if !comingUp.isEmpty {
                    SectionHeading(title: isRaceDay ? "Coming up" : "After that", actionTitle: "See Schedule") {
                        app.shell.showSchedule()
                    }
                    PosterRow(races: comingUp)
                }
                if let story = app.library.news?.lead {
                    SectionHeading(title: "Top story", actionTitle: "All News") { app.shell.select(.news) }
                    StoryCard(article: story)
                }
            }
            .padding(.bottom, 24)
            .pageBackground()
        }
        .background(Color(.appBackground))
        .navigationTitle("Today")
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar { ProfileToolbarItem() }
    }

    @ViewBuilder
    private var hero: some View {
        if let weekend = app.liveWeekends.first, let live = app.live.snapshot(weekend.id) {
            LiveHero(weekend: weekend, live: live)
        } else if let nextRace {
            NextRaceHero(weekend: nextRace)
        }
    }
}

/// The round button that opens Settings, on Today and News.
struct ProfileToolbarItem: ToolbarContent {
    @Environment(AppModel.self) private var app

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button {
                app.shell.showsSettings = true
            } label: {
                Text(app.settings.initial)
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
            }
            .accessibilityLabel("Your profile and settings")
        }
    }
}

// MARK: - Heroes

private struct LiveHero: View {
    let weekend: RaceWeekend
    let live: LiveSnapshot
    @Environment(AppModel.self) private var app

    var body: some View {
        Button {
            app.open(weekend)
        } label: {
            // The panel covers the lowest part of the circuit.
            VStack(spacing: -69) {
                if let image = weekend.circuitImage {
                    CircuitWithCars(
                        imageName: image,
                        path: app.library.path(forImage: image),
                        cars: live.cars,
                        lapSeconds: live.race.lapSeconds,
                        leaderFraction: live.race.leaderFraction,
                        start: app.live.carStart,
                        big: 22,
                        small: 9,
                        label: "\(weekend.venueShort ?? weekend.title), \(live.cars.count) cars on track"
                    )
                    .padding(.horizontal, -Theme.circuitBleed)
                } else {
                    CircuitHero(name: nil, series: weekend.series).padding(.bottom, 90)
                }
                panel
            }
        }
        .buttonStyle(.pressable)
        .accessibilityHint("Opens the live race")
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            SplitRow {
                Text(weekend.title)
                    .font(.title2.bold())
                    .foregroundStyle(Color(.ink))
                    .multilineTextAlignment(.leading)
            } trailing: {
                LiveBadge()
            }
            SplitRow {
                Text(live.progress)
            } trailing: {
                Text(live.remaining)
            }
            .font(.subheadline.weight(.medium))
            .monospacedDigit()
            .foregroundStyle(Color(.inkSecondary))
            .padding(.top, 12)
            ProgressTicks(done: live.ticksDone, total: live.tickCount, size: .panel, label: live.progress)
                .accessibilityHidden(true)
                .padding(.top, 5)
                .padding(.bottom, 14)
            ForEach(Array(live.cars.prefix(3).enumerated()), id: \.element.id) { index, car in
                Hairline()
                row(car, position: index + 1)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 17)
        .padding(.bottom, 11)
        .materialPanel(radius: 32)
        .padding(.horizontal, Theme.margin)
    }

    private func row(_ car: LiveCar, position: Int) -> some View {
        let isHidden = app.privacy.isHiding
        let gap = position == 1 ? "Leader" : GapText.gap(car.gap)
        return HStack(spacing: 0) {
            Text("\(position)")
                .font(.headline)
                .foregroundStyle(Color(.inkSecondary))
                .padding(.trailing, 6)
                .frame(minWidth: 26, alignment: .leading)
            SplitRow {
                Text(car.name)
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                    .blur(radius: isHidden ? 9 : 0)
            } trailing: {
                Text(gap)
                    .font(.subheadline.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(Color(.inkSecondary))
            }
        }
        .frame(minHeight: 42.5)
        .accessibilityElement()
        .accessibilityLabel(isHidden ? "Position \(position), hidden" : "Position \(position), \(car.name), \(gap)")
    }
}

/// The next race, for a quiet day or before the first start on a race day.
private struct NextRaceHero: View {
    let weekend: RaceWeekend
    @Environment(AppModel.self) private var app

    var body: some View {
        Button {
            app.open(weekend)
        } label: {
            VStack(spacing: weekend.circuitImage == nil ? 24 : -45) {
                CircuitHero(name: weekend.circuitImage, series: weekend.series)
                    .padding(.top, weekend.circuitImage == nil ? 40 : 0)
                TimelineView(.everyMinute) { _ in panel }
            }
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the race")
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Next race, \(weekend.series.label)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color(.inkSecondary))
            Text(weekend.title)
                .font(.title.bold())
                .foregroundStyle(Color(.ink))
                .multilineTextAlignment(.leading)
                .padding(.top, 2)
                .padding(.bottom, 11)
            Hairline()
            ViewThatFits(in: .horizontal) {
                HStack {
                    startText
                    Spacer()
                    countdownText
                }
                VStack(alignment: .leading, spacing: 4) {
                    startText
                    countdownText
                }
            }
            .foregroundStyle(Color(.ink))
            .padding(.vertical, 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 9)
        .materialPanel(radius: 32)
        .padding(.horizontal, Theme.margin)
    }

    private var startText: some View {
        Text("\(RaceTime.weekday(weekend.raceStart)), \(RaceTime.time(weekend.raceStart))")
            .font(.body.weight(.medium))
            .monospacedDigit()
    }

    private var countdownText: some View {
        Text("In \(RaceTime.countdown(from: app.now, to: weekend.raceStart))")
            .font(.headline)
            .monospacedDigit()
    }
}

// MARK: - Cards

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

private struct PosterRow: View {
    let races: [RaceWeekend]
    @Environment(AppModel.self) private var app

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 12) {
                ForEach(races) { weekend in
                    Button { app.open(weekend) } label: { RacePoster(weekend: weekend) }
                        .buttonStyle(.pressable)
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, Theme.margin, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }
}

private struct StoryCard: View {
    let article: Article
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(AppModel.self) private var app

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 14))
        Button {
            app.shell.push(.article(id: article.id))
        } label: {
            layout {
                CroppedPicture(name: article.image, pictureSize: 152, offset: CGSize(width: -30, height: -28))
                    .frame(width: 104, height: 96)
                    .clipShape(RoundedRectangle.card(21))
                VStack(alignment: .leading, spacing: 4) {
                    Text(article.title)
                        .font(.headline)
                        .foregroundStyle(Color(.ink))
                    Text(article.shortByline)
                        .font(.footnote)
                        .foregroundStyle(Color(.inkSecondary))
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(10)
            .cardBackground(radius: 30)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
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
