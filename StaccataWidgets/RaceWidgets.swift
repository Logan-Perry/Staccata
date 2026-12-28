//
//  RaceWidgets.swift
//  StaccataWidgets
//

import SwiftUI
import WidgetKit

// MARK: - Races today

struct RacesTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RacesToday", provider: RaceProvider()) { RacesTodayView(entry: $0).environment(\.seriesPalette, $0.palette) }
            .configurationDisplayName("Races Today")
            .description("What is on now, and everything else today.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryCircular])
            .contentMarginsDisabled()
    }
}

struct RacesTodayView: View {
    let entry: RaceEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let state = entry.state {
            content(state)
        } else {
            Color.clear.widgetCard(link: nil)
        }
    }

    @ViewBuilder
    private func content(_ state: WidgetState) -> some View {
        switch family {
        case .systemMedium:
            MediumDay(state: state).widgetCard(link: state.dayLink).oneSentence(state.spokenDay)
        case .systemLarge:
            LargeDay(state: state).widgetCard(link: state.dayLink).oneSentence(state.spokenDay)
        case .accessoryRectangular:
            OnNowLines(state: state)
        case .accessoryCircular:
            CircleRace(race: state.main, state: state)
        default:
            SmallRace(race: state.main, state: state)
        }
    }
}

// MARK: - Next race

struct NextRaceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextRace", provider: RaceProvider()) { NextRaceView(entry: $0).environment(\.seriesPalette, $0.palette) }
            .configurationDisplayName("Next Race")
            .description("Counts down to the start.")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline, .accessoryRectangular, .accessoryCircular])
            .contentMarginsDisabled()
    }
}

struct NextRaceView: View {
    let entry: RaceEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let state = entry.state {
            switch family {
            case .systemMedium: MediumNext(race: state.next, state: state)
            case .accessoryInline: InlineNext(race: state.next, state: state)
            case .accessoryRectangular: NextLines(race: state.next, state: state)
            case .accessoryCircular: CircleRace(race: state.next, state: state)
            default: SmallRace(race: state.next, state: state)
            }
        } else {
            Color.clear.widgetCard(link: nil)
        }
    }
}

private struct SmallRace: View {
    let race: RaceWeekend?
    let state: WidgetState

    var body: some View {
        if let race {
            PictureWidget(title: race.spokenName, detail: state.status(of: race), isLive: state.isLive(race)) { width in
                WidgetTrack(circuit: race.circuitImage, size: .big, width: width)
            }
            .widgetCard(link: .race(race.id))
            .oneSentence(state.spoken(race))
        } else {
            NothingYet(text: "No races for the series you follow").widgetCard(link: nil)
        }
    }
}

private struct MediumNext: View {
    let race: RaceWeekend?
    let state: WidgetState

    var body: some View {
        if let race {
            let rain = state.rain(at: race)
            VStack(alignment: .leading, spacing: 1) {
                Group {
                    Text(race.spokenName).font(.title2.weight(.semibold)).ink()
                    Text(state.start(of: race)).font(.subheadline).inkSecondary()
                    Spacer(minLength: 4)
                    Text(state.countdown(to: race)).font(.title2.weight(.semibold)).ink()
                }
                // The track is beside these. Only the rain runs on under it.
                .padding(.trailing, 176)
                if let rain { Text(rain).font(.subheadline).inkSecondary() }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                GeometryReader { proxy in
                    WidgetTrack(circuit: race.circuitImage, size: .big, width: 192)
                        .position(x: proxy.size.width - 100, y: proxy.size.height * (rain == nil ? 0.5 : 0.46))
                }
            }
            .padding(.leading, 16)
            .padding(.vertical, 14)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .widgetCard(link: .race(race.id))
            .oneSentence("\(race.spokenName) starts at \(state.start(of: race)), in \(state.countdown(to: race))\(rain.map { ". \($0)" } ?? "")")
        } else {
            NothingYet(text: "No races for the series you follow").widgetCard(link: nil)
        }
    }
}

// MARK: - Today by the hour

/// By the hour, or a plain list when the text is too large for that.
private struct MediumDay: View {
    let state: WidgetState
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize <= .xLarge {
            DayByHour(state: state)
        } else if let day = state.day {
            ViewThatFits(in: .vertical) {
                list(day.races.prefix(4))
                list(day.races.prefix(3))
                list(day.races.prefix(2))
            }
            .padding(.horizontal, 16)
            .frame(maxHeight: .infinity)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }

    private func list(_ races: some RandomAccessCollection<RaceWeekend>) -> some View {
        VStack(spacing: 6) {
            ForEach(races) { race in
                HStack(spacing: 10) {
                    MiniHelmet(series: race.series)
                    Text(race.spokenName).font(.body.weight(.semibold)).ink().layoutPriority(1)
                    Spacer(minLength: 0)
                    Text(state.time(of: race)).font(.body).inkSecondary()
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            }
        }
    }
}

/// The card of Today in small: a bar for each race on one time axis, and a line for now.
private struct DayByHour: View {
    let state: WidgetState
    @Environment(\.dynamicTypeSize) private var typeSize
    private let rowHeight: CGFloat = 28, labelHeight: CGFloat = 18
    private static let edge: CGFloat = 16

    private struct Place: Identifiable {
        let race: RaceWeekend
        let bar: ClosedRange<CGFloat>
        let nameX: CGFloat
        /// The name goes above the bar when there is no room to the right of it.
        let isBeside: Bool
        let top: CGFloat
        let height: CGFloat

        var id: String { race.id }
    }

    var body: some View {
        if let day = state.day {
            GeometryReader { proxy in
                let axis = DayAxis(races: day.races, day: day.date, now: state.now, width: proxy.size.width, inset: 14, shortestBar: 24)
                let isToday = RaceTime.isSameDay(day.date, state.now)
                let bottom = proxy.size.height - labelHeight - 12
                let places = places(day.races, axis: axis, width: proxy.size.width, room: bottom - 11)
                ZStack(alignment: .topLeading) {
                    ForEach(places) { place in row(place, width: proxy.size.width) }
                    if isToday {
                        Rectangle().frame(width: 2, height: bottom - 9).ink().offset(x: axis.x(state.now) - 1, y: 13)
                    }
                    labels(axis, isToday: isToday, width: proxy.size.width).offset(y: bottom + 2)
                }
            }
        } else {
            NothingYet(text: "No races for the series you follow")
        }
    }

    private func places(_ races: [RaceWeekend], axis: DayAxis, width: CGFloat, room: CGFloat) -> [Place] {
        let right = width - Self.edge
        var places: [Place] = [], top: CGFloat = 0
        for race in races {
            let bar = axis.bar(of: race)
            let name = TextWidth.of(race.spokenName, .subheadline, .semibold, typeSize)
            let time = TextWidth.of(state.time(of: race), .subheadline, .regular, typeSize)
            let isBeside = bar.upperBound + 14 + name + 10 + time <= right
            let nameX = isBeside ? bar.upperBound + 14 : max(Self.edge, min(bar.lowerBound - 6, right - name - 10 - time))
            let height = isBeside ? rowHeight : rowHeight + 21
            // More races than fit are left out at the end, not squeezed.
            guard top + height <= room + 2 else { break }
            places.append(Place(race: race, bar: bar, nameX: nameX, isBeside: isBeside, top: top + 11, height: height))
            top += height
        }
        return places
    }

    private func row(_ place: Place, width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            WidgetBar(
                series: place.race.series, from: place.bar.lowerBound, to: place.bar.upperBound,
                middle: place.isBeside ? rowHeight / 2 : rowHeight + 7
            )
            HStack(spacing: 10) {
                Text(place.race.spokenName).fontWeight(.semibold).ink()
                Spacer(minLength: 0)
                Text(state.time(of: place.race)).inkSecondary()
            }
            .font(.subheadline)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: max(0, width - Self.edge - place.nameX), height: rowHeight)
            .offset(x: place.nameX)
        }
        .frame(width: width, height: place.height, alignment: .topLeading)
        .offset(y: place.top)
    }

    private func labels(_ axis: DayAxis, isToday: Bool, width: CGFloat) -> some View {
        let nowX = axis.x(state.now)
        return ZStack(alignment: .topLeading) {
            Color.clear.frame(height: 1)
            ForEach(axis.labels, id: \.hour) { label in
                let x = axis.x(hour: Double(label.hour))
                if !isToday || abs(x - nowX) >= 34 {
                    Text(label.text).inkSecondary().fixedSize()
                        .alignmentGuide(.leading) { $0.width / 2 - min(x, width - 12 - $0.width / 2) }
                }
            }
            if isToday {
                Text("Now").fontWeight(.semibold).ink().fixedSize()
                    .alignmentGuide(.leading) { $0.width / 2 - min(max(nowX, 12 + $0.width / 2), width - 12 - $0.width / 2) }
            }
        }
        .font(.footnote)
        .frame(width: width, alignment: .topLeading)
    }
}

/// The race that is on with a big track, then a row for each race today.
private struct LargeDay: View {
    let state: WidgetState

    var body: some View {
        if let day = state.day, let main = state.main {
            // With larger text the rows come first, and the track gets what is left.
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(main.spokenName).font(.title2.weight(.semibold)).ink()
                        Text(state.isLive(main) ? main.series.label : state.status(of: main)).font(.subheadline).inkSecondary()
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    Spacer(minLength: 8)
                    if state.isLive(main) { LiveLabel() }
                }
                GeometryReader { proxy in
                    let width = min(300, proxy.size.height * 1.3 * 4 / 3)
                    if proxy.size.height > 60 {
                        WidgetTrack(circuit: main.circuitImage, size: .big, width: width)
                            .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                    }
                }
                ForEach(day.races.prefix(4)) { race in
                    if race != day.races.first { Hairline(color: Color(.solidHairline)) }
                    HStack(spacing: 10) {
                        MiniHelmet(series: race.series)
                        Text(race.spokenName).fontWeight(.semibold).ink()
                        Spacer(minLength: 8)
                        Text(state.time(of: race)).inkSecondary()
                    }
                    .font(.body)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(minHeight: 42)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        } else {
            NothingYet(text: "No races for the series you follow")
        }
    }
}

// MARK: - Coming up

struct ComingUpWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ComingUp", provider: RaceProvider()) { ComingUpView(entry: $0).environment(\.seriesPalette, $0.palette) }
            .configurationDisplayName("Coming Up")
            .description("The next day with races.")
            .supportedFamilies([.systemMedium])
            .contentMarginsDisabled()
    }
}

struct ComingUpView: View {
    let entry: RaceEntry

    var body: some View {
        if let state = entry.state, let day = state.coming {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(day.name(now: state.now)).font(.headline).ink()
                    Spacer(minLength: 8)
                    Text(RaceTime.monthDay(day.date)).font(.subheadline).inkSecondary()
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                HStack(spacing: 8) {
                    ForEach(day.races.prefix(2)) { race($0) }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .widgetCard(link: day.races.first.map { .weekend(RaceWeek.monday(of: $0.raceStart)) })
            .oneSentence(state.spokenComing)
        } else {
            NothingYet(text: entry.state == nil ? "" : "No races for the series you follow").widgetCard(link: nil)
        }
    }

    private func race(_ race: RaceWeekend) -> some View {
        VStack(spacing: 0) {
            GeometryReader { proxy in
                let width = min(proxy.size.width, proxy.size.height * 1.3 * 4 / 3)
                WidgetTrack(circuit: race.circuitImage, size: width > 140 ? .big : .small, width: width)
                    .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
            }
            HStack(spacing: 4) {
                Text(race.spokenName).fontWeight(.semibold).ink()
                Text(RaceTime.shortTime(race.raceStart)).inkSecondary()
            }
            .font(.subheadline)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Lock Screen

/// "The Glen at 12:10 PM"
private struct InlineNext: View {
    let race: RaceWeekend?
    let state: WidgetState

    var body: some View {
        Group {
            if let race {
                let isToday = RaceTime.isSameDay(race.raceStart, state.now)
                let day = isToday ? "at" : RaceTime.shortWeekday(race.raceStart)
                Text("\(race.spokenName) \(day) \(RaceTime.shortTime(race.raceStart))").widgetURL(AppLink.race(race.id).url)
            } else {
                Text("No races")
            }
        }
        .containerBackground(for: .widget) { Color.clear }
    }
}

/// The next race in three lines, with the outline of its track.
private struct NextLines: View {
    let race: RaceWeekend?
    let state: WidgetState

    var body: some View {
        if let race {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(race.spokenName).font(.headline).widgetAccentable()
                    Text(state.start(of: race)).font(.subheadline.weight(.medium))
                    Text(state.status(of: race)).font(.subheadline).foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity, alignment: .leading)
                TrackOutline(circuit: race.circuitImage)
                    .stroke(style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .frame(width: 54, height: 36)
                    .padding(2)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .lockWidget(link: .race(race.id))
            .oneSentence(state.spoken(race))
        } else {
            Text("No races").frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .lockWidget(link: nil)
        }
    }
}

/// The races that are on now, or the next one when nothing is.
private struct OnNowLines: View {
    let state: WidgetState

    var body: some View {
        if state.live.isEmpty {
            NextLines(race: state.next, state: state)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                Text("On now").font(.footnote).foregroundStyle(.secondary)
                ForEach(state.live.prefix(2)) { race in
                    Text("\(race.spokenName), to \(RaceTime.clock(race.raceEnd))").font(.subheadline.weight(.medium)).widgetAccentable()
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .lockWidget(link: state.live.first.map { .race($0.id) })
            .oneSentence(state.live.prefix(2).map(state.spoken).joined(separator: ". "))
        }
    }
}

/// The outline of the track with the time the race ends, or a ring with the time to the start.
private struct CircleRace: View {
    let race: RaceWeekend?
    let state: WidgetState

    var body: some View {
        if let race {
            ZStack {
                if state.isLive(race) {
                    AccessoryWidgetBackground()
                    VStack(spacing: 1) {
                        TrackOutline(circuit: race.circuitImage, isUpright: true)
                            .stroke(style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                            .frame(width: 32, height: 30)
                            .widgetAccentable()
                        Text(RaceTime.clock(race.raceEnd)).font(.caption2.weight(.semibold))
                    }
                    .padding(.top, 3)
                } else {
                    Gauge(value: state.closeness(of: race)) {
                        EmptyView()
                    } currentValueLabel: {
                        VStack(spacing: -1) {
                            Text(state.shortCountdown(to: race)).font(.body.weight(.semibold))
                            Text(race.spokenName.replacingOccurrences(of: "The ", with: "")).font(.caption2)
                        }
                        .minimumScaleFactor(0.6)
                    }
                    .gaugeStyle(.accessoryCircularCapacity)
                }
            }
            .lineLimit(1)
            .dynamicTypeSize(...DynamicTypeSize.large)
            .lockWidget(link: .race(race.id))
            .oneSentence(state.spoken(race))
        } else {
            Image(systemName: "flag.checkered").lockWidget(link: nil)
        }
    }
}
