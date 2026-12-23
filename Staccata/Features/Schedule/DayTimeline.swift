//
//  DayTimeline.swift
//  Staccata
//

import SwiftUI

/// One block on the timeline.
struct TimelineBlock: Identifiable, Hashable {
    let id: String
    let weekend: RaceWeekend
    /// "Practice 1", "Race", or "Race 2" when a weekend has more than one.
    let label: String
    let isRace: Bool
    let start: Date
    let end: Date
    /// `false` when `end` is only a guess and should not be shown.
    let endIsKnown: Bool
    /// Which column the block sits in, and how many share the width.
    var column = 0
    var columns = 1

    /// Very short sessions are drawn taller than their time, so they take up a little more of the day.
    var visibleEnd: Date {
        max(end, start.addingTimeInterval((DayTimeline.shortestBlock + 3) / DayTimeline.hourHeight * 3600))
    }
}

extension AppModel {
    /// Races and sessions on a day, with overlapping ones placed side by side.
    func timelineBlocks(on day: Date) -> [TimelineBlock] {
        let midnight = RaceTime.startOfDay(day)
        let nextMidnight = RaceTime.adding(days: 1, to: midnight)
        let blocks = weekends.flatMap { weekend in
            weekend.sessions.map { session in
                let isMain = session.id == weekend.race?.id
                return TimelineBlock(
                    id: session.id,
                    weekend: weekend,
                    label: weekend.label(for: session),
                    isRace: session.kind == .race,
                    start: session.start,
                    // An hour stands in for a finish time that was not published.
                    end: isMain ? weekend.raceEnd : session.end ?? session.start.addingTimeInterval(3600),
                    endIsKnown: isMain ? weekend.raceEndIsKnown : session.end != nil
                )
            }
        }
        .filter { $0.start < nextMidnight && $0.end > midnight }
        .sorted { ($0.start, $0.id) < ($1.start, $1.id) }

        var placed: [TimelineBlock] = []
        var group: [TimelineBlock] = []
        var groupEnd = Date.distantPast
        func closeGroup() {
            let count = (group.map(\.column).max() ?? 0) + 1
            placed += group.map { block in
                var block = block
                block.columns = count
                return block
            }
            group = []
        }
        for var block in blocks {
            if block.start >= groupEnd {
                closeGroup()
                groupEnd = .distantPast
            }
            let taken = Set(group.filter { $0.visibleEnd > block.start }.map(\.column))
            block.column = (0...group.count).first { !taken.contains($0) } ?? 0
            group.append(block)
            groupEnd = max(groupEnd, block.visibleEnd)
        }
        closeGroup()
        return placed
    }
}

/// One day, hour by hour. Today also has a line at the current time.
struct DayTimeline: View {
    static let hourHeight: CGFloat = 70
    static let shortestBlock: CGFloat = 44
    /// How much room a long empty part of the day keeps.
    private static let foldHeight: CGFloat = 64
    private static let firstLine: CGFloat = 14
    private static let left: CGFloat = 58
    private static let gap: CGFloat = 6

    let day: Date
    let now: Date
    let blocks: [TimelineBlock]
    @Environment(AppModel.self) private var app

    private var isToday: Bool { RaceTime.isSameDay(day, now) }

    private var firstHour: Int { Self.firstHour(of: blocks, on: day, isToday: isToday) }

    /// Today starts at 8 AM, or earlier when a session does. Other days start with their first session,
    /// so it is always on screen.
    static func firstHour(of blocks: [TimelineBlock], on day: Date, isToday: Bool) -> Int {
        var hours = blocks.map { block -> Double in
            let start = RaceTime.hour(of: block.start, on: day)
            // A race from the day before shows its last hours.
            return start >= 0 ? start : min(8, max(0, RaceTime.hour(of: block.end, on: day) - (isToday ? 2 : 3)))
        }
        if isToday { hours.append(8) }
        return Int((hours.min() ?? 8).rounded(.down))
    }

    /// One line after the last session.
    private var lastHour: Int {
        let end = blocks.map { min(24, hour($0.end)) }.max() ?? 18
        return min(24, max(firstHour + 2, Int(end.rounded(.down)) + 1))
    }

    /// Parts of the day with nothing on for at least four whole hours. They are folded up, or the next
    /// session would be far below the screen. Today stays whole for the now line.
    private var folds: [Range<Int>] {
        guard !isToday else { return [] }
        var folds: [Range<Int>] = []
        var free = Double(firstHour)
        for block in blocks.sorted(by: { $0.start < $1.start }) {
            let from = Int(free.rounded(.up)), to = Int(hour(block.start).rounded(.down))
            if to - from >= 4 { folds.append(from..<to) }
            free = max(free, hour(block.visibleEnd))
        }
        return folds
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .topLeading) {
                hourLines
                foldLabels
                ForEach(blocks) { block in
                    button(block, width: width - Self.left - Theme.margin)
                }
                if isToday { nowLine }
            }
        }
        .frame(height: y(Double(lastHour)) + 16)
    }

    private func hour(_ date: Date) -> Double { RaceTime.hour(of: date, on: day) }

    private func y(_ hour: Double) -> CGFloat {
        var y = (hour - Double(firstHour)) * Self.hourHeight + Self.firstLine
        for fold in folds where hour > Double(fold.lowerBound) {
            let share = min(1, (hour - Double(fold.lowerBound)) / Double(fold.count))
            y -= share * (CGFloat(fold.count) * Self.hourHeight - Self.foldHeight)
        }
        return y
    }

    private var foldLabels: some View {
        ForEach(folds, id: \.lowerBound) { fold in
            Text("Nothing until \(Self.label(fold.upperBound))")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color(.inkSecondary))
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .frame(height: Self.foldHeight)
                .offset(x: Self.left + 4, y: y(Double(fold.lowerBound)))
        }
    }

    private var hourLines: some View {
        ForEach((firstHour...lastHour).filter { hour in !folds.contains { $0.dropFirst().contains(hour) } }, id: \.self) { hour in
            HStack(spacing: 10) {
                Text(Self.label(hour))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 48, alignment: .trailing)
                    // The time pill covers this label.
                    .opacity(isToday && abs(y(Double(hour)) - y(self.hour(now))) < 24 ? 0 : 1)
                Hairline()
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(height: 16)
            .padding(.trailing, Theme.margin)
            .offset(y: y(Double(hour)) - 8)
        }
        .accessibilityHidden(true)
    }

    private static func label(_ hour: Int) -> String {
        switch hour {
        case 0, 24: "12 AM"
        case 12: "Noon"
        case ..<12: "\(hour) AM"
        default: "\(hour - 12) PM"
        }
    }

    private func button(_ block: TimelineBlock, width: CGFloat) -> some View {
        let columns = CGFloat(block.columns)
        let blockWidth = (width - Self.gap * (columns - 1)) / columns
        let beganEarlier = hour(block.start) < Double(firstHour)
        let top = beganEarlier ? 0 : y(hour(block.start))
        let height = max(Self.shortestBlock, y(min(24, hour(block.end))) - 3 - top)
        let track = BlockLabel.showsPicture(block, height: height) ? block.weekend.trackKey(in: "timeline-\(block.id)") : nil
        return Button {
            if block.isRace {
                app.open(block.weekend, from: track)
            } else {
                app.shell.push(.race(weekendID: block.weekend.id), from: track)
            }
        } label: {
            BlockLabel(
                block: block, day: day, width: blockWidth, height: height,
                runsOffTop: beganEarlier, runsOffBottom: hour(block.end) > 24, now: now, trackKey: track
            )
        }
        .buttonStyle(.pressable)
        .offset(x: Self.left + CGFloat(block.column) * (blockWidth + Self.gap), y: top)
    }

    private var nowLine: some View {
        HStack(spacing: 0) {
            Text(RaceTime.clock(now))
                .font(.system(size: 13, weight: .bold))
                .monospacedDigit()
                .foregroundStyle(Color(.appBackground))
                .frame(minWidth: 47, minHeight: 22)
                .background(Color(.ink), in: .capsule)
                .padding(.leading, 4)
            Rectangle()
                .fill(Color(.ink))
                .frame(height: 2)
                .background(Color(.appBackground).opacity(0.5).padding(.vertical, -1))
        }
        .offset(y: y(hour(now)) - 11)
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel("Now, \(RaceTime.time(now))")
    }
}

private struct BlockLabel: View {
    let block: TimelineBlock
    /// The day that is shown. A long race can start or end on another one.
    let day: Date
    let width: CGFloat
    let height: CGFloat
    let runsOffTop: Bool
    let runsOffBottom: Bool
    let now: Date
    let trackKey: String?
    @Environment(AppModel.self) private var app

    /// Only blocks that are tall enough have room for the track.
    static func showsPicture(_ block: TimelineBlock, height: CGFloat) -> Bool {
        height >= (block.columns == 1 ? 280 : 170)
    }

    private var weekend: RaceWeekend { block.weekend }
    private var isWide: Bool { block.columns == 1 }
    /// About an hour and a half or less, with room for two lines at most.
    private var isShort: Bool { height < 100 }
    private var live: LiveSnapshot? {
        block.isRace && block.id == weekend.race?.id && app.isLive(weekend) ? app.live.snapshot(weekend.id) : nil
    }

    private var shape: UnevenRoundedRectangle {
        let radius: CGFloat = min(24, height / 3)
        let top = runsOffTop ? 0 : radius, bottom = runsOffBottom ? 0 : radius
        return UnevenRoundedRectangle(
            topLeadingRadius: top, bottomLeadingRadius: bottom, bottomTrailingRadius: bottom, topTrailingRadius: top, style: .continuous
        )
    }

    var body: some View {
        Group {
            if isShort { shortText } else { tallText }
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(weekend.series.onColor)
        .frame(width: width, height: height, alignment: isShort ? .leading : .topLeading)
        .background { picture }
        .background(weekend.series.color)
        .clipShape(shape)
        .lightRim(in: shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenText)
    }

    private var shortText: some View {
        // The shortest blocks only fit one line, so wide ones put both parts beside each other.
        let layout = isWide && height < 56
            ? AnyLayout(HStackLayout(spacing: 8))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: isWide ? 1 : 0))
        return layout {
            Text(isWide ? weekend.title : weekend.shortTitle)
                .font(isWide ? .headline : .subheadline.bold())
            if isWide && height < 56 { Spacer(minLength: 0) }
            ViewThatFits(in: .horizontal) {
                Text("\(block.label), \(RaceTime.time(block.start))")
                Text(block.label)
            }
            .font(isWide ? .subheadline.weight(.medium) : .footnote.weight(.medium))
        }
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.horizontal, isWide ? 18 : 12)
    }

    private var tallText: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(isWide ? weekend.title : weekend.shortTitle)
                .font(isWide ? .title2.bold() : .headline)
                .lineLimit(height > 150 ? 2 : 1)
                .minimumScaleFactor(0.7)
            if isWide {
                Text(subtitle)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            HStack(spacing: 7) {
                if live != nil { PulsingDot(color: weekend.series.onColor, size: 7) }
                Text(status)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        // A block is as tall as its time span, so text stops growing before it spills out.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, isWide ? 18 : 14)
        .padding(.top, isWide ? 14 : 10)
        .padding(.bottom, isWide ? 15 : 11)
    }

    private var spokenText: String {
        if isShort { return "\(weekend.title), \(block.label), \(RaceTime.time(block.start))" }
        return "\(weekend.title), \(isWide ? subtitle + ", " : "")\(status)"
    }

    @ViewBuilder
    private var picture: some View {
        if let image = weekend.circuitImage, Self.showsPicture(block, height: height) {
            CircuitPicture(name: image, series: weekend.series, width: isWide ? width + 4 : width - 3, trackKey: trackKey)
        }
    }

    private var subtitle: String {
        var time = "From \(RaceTime.time(block.start))"
        if block.endIsKnown {
            time = "Until \(RaceTime.time(block.end))"
            if !RaceTime.isSameDay(block.end, day) { time += " \(RaceTime.weekday(block.end))" }
        }
        // The channel is only known for the race.
        guard block.isRace, let watch = weekend.watch else { return time }
        return "\(time), on \(watch.name)"
    }

    private var status: String {
        if let live { return live.progress }
        guard block.isRace else { return "\(block.label), \(RaceTime.time(block.start))" }
        // "Race" goes without saying, "Race 2" does not.
        guard block.label != SessionKind.race.label else { return moment }
        return "\(block.label), \(moment.prefix(1).lowercased() + moment.dropFirst())"
    }

    private var moment: String {
        if block.end <= now { return "Finished" }
        if block.start <= now { return "On now" }
        if RaceTime.isSameDay(block.start, now) { return "Starts in \(RaceTime.countdown(from: now, to: block.start))" }
        if RaceTime.isSameDay(block.start, day) { return "Starts \(RaceTime.time(block.start))" }
        return "Started \(RaceTime.weekday(block.start)), \(RaceTime.time(block.start))"
    }
}
