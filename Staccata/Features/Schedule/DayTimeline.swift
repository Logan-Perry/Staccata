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
    func visibleEnd(in scale: DayScale) -> Date {
        max(end, start.addingTimeInterval((DayScale.shortestBlock + 3) / scale.hourHeight * 3600))
    }
}

extension AppModel {
    /// Races and sessions on a day, with overlapping ones placed side by side.
    func timelineBlocks(on day: Date, scale: DayScale) -> [TimelineBlock] {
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
            let taken = Set(group.filter { $0.visibleEnd(in: scale) > block.start }.map(\.column))
            block.column = (0...group.count).first { !taken.contains($0) } ?? 0
            group.append(block)
            groupEnd = max(groupEnd, block.visibleEnd(in: scale))
        }
        closeGroup()
        return placed
    }
}

/// Where things are on a day that runs from midnight to midnight.
struct DayScale: Equatable {
    static let range: ClosedRange<CGFloat> = 44...220
    static let standard: CGFloat = 70
    static let shortestBlock: CGFloat = 44
    private static let firstLine: CGFloat = 14

    /// Pinching changes this.
    var hourHeight = Self.standard

    /// Room for both midnight lines and their labels.
    var height: CGFloat { y(24) + 16 }

    func y(_ hour: Double) -> CGFloat { hour * hourHeight + Self.firstLine }

    func hour(atY y: CGFloat) -> Double { (y - Self.firstLine) / hourHeight }

    /// The top and bottom of a block. Races that go past midnight run off the edge of the day.
    func span(of block: TimelineBlock, on day: Date) -> ClosedRange<CGFloat> {
        let start = RaceTime.hour(of: block.start, on: day), end = RaceTime.hour(of: block.end, on: day)
        let top = start < 0 ? 0 : y(start)
        return top...max(top + Self.shortestBlock, end > 24 ? height : y(end) - 3)
    }
}

/// The hours of a day with its sessions. Swiping sideways brings in the day before or after: the hours
/// stay where they are, and the sessions follow the finger.
struct DayTimeline: View {
    static let left: CGFloat = 58

    let day: Date
    let now: Date
    let scale: DayScale
    let isPinching: Bool
    /// Called as soon as a swipe is let go, with the day that is sliding in.
    let onSwipe: (Date) -> Void
    /// Called when the new day has come to rest.
    let onSettle: () -> Void

    @State private var drag: CGFloat = 0
    @State private var isSwiping = false
    @State private var swipes = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The neighbors are only there while they can be seen.
    private var days: [Date] {
        (isSwiping ? [-1, 0, 1] : [0]).map { RaceTime.adding(days: $0, to: day) }
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .topLeading) {
                HourLines(scale: scale, hiddenHour: RaceTime.isSameDay(day, now) ? RaceTime.hour(of: now, on: day) : nil)
                ZStack(alignment: .topLeading) {
                    ForEach(days, id: \.self) { shown in
                        DayBlocks(day: shown, now: now, scale: scale, width: width - Self.left - Theme.margin)
                            .offset(x: Self.left + position(of: shown, width: width))
                            // Lets go of a block that was touched by one of the two fingers.
                            .disabled(isPinching)
                            .accessibilityHidden(shown != day)
                    }
                }
                .frame(width: width, height: scale.height, alignment: .topLeading)
                // Sessions slide away behind the hours.
                .clipShape(AfterHours())
                ForEach(days.filter { RaceTime.isSameDay($0, now) }, id: \.self) { today in
                    NowLine(now: now)
                        .offset(x: position(of: today, width: width), y: scale.y(RaceTime.hour(of: now, on: today)) - 11)
                }
            }
            .contentShape(Rectangle())
            .gesture(HorizontalPan(
                onDrag: { distance in
                    guard !isPinching else { return }
                    isSwiping = true
                    drag = reduceMotion ? 0 : distance
                },
                onRelease: { distance, speed in release(distance: distance, speed: speed, width: width) }
            ))
        }
        .frame(height: scale.height)
        .onChange(of: isPinching) { _, isPinching in
            if isPinching { release(distance: 0, speed: 0, width: 1) }
        }
    }

    private func position(of shown: Date, width: CGFloat) -> CGFloat {
        CGFloat(RaceTime.days(from: day, to: shown)) * width + drag
    }

    private func release(distance: CGFloat, speed: CGFloat, width: CGFloat) {
        guard isSwiping else { return }
        // Where the finger was heading, so a short flick is enough.
        let goal = distance + speed * 0.2
        let step = abs(goal) > width / 2 && goal * distance > 0 ? (goal < 0 ? 1 : -1) : 0
        if step != 0 {
            // The new day takes over at once. Moving the drag by a page keeps everything where it is.
            onSwipe(RaceTime.adding(days: step, to: day))
            if !reduceMotion { drag += CGFloat(step) * width }
        }
        swipes += 1
        let swipe = swipes
        withAnimation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.92)) {
            drag = 0
        } completion: {
            // Another swipe may have started in the meantime.
            guard swipe == swipes, drag == 0 else { return }
            isSwiping = false
            if step != 0 { onSettle() }
        }
    }
}

/// Everything to the right of the hours.
private struct AfterHours: Shape {
    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: DayTimeline.left - 3, y: rect.minY, width: rect.width, height: rect.height))
    }
}

private struct HourLines: View {
    let scale: DayScale
    /// The time pill covers the label closest to it.
    let hiddenHour: Double?

    var body: some View {
        ForEach(0...24, id: \.self) { hour in
            HStack(spacing: 10) {
                Text(Self.label(hour))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 48, alignment: .trailing)
                    .opacity(isCovered(hour) ? 0 : 1)
                Hairline()
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(height: 16)
            .padding(.trailing, Theme.margin)
            .offset(y: scale.y(Double(hour)) - 8)
        }
        .accessibilityHidden(true)
    }

    private func isCovered(_ hour: Int) -> Bool {
        hiddenHour.map { abs(scale.y(Double(hour)) - scale.y($0)) < 24 } ?? false
    }

    private static func label(_ hour: Int) -> String {
        switch hour {
        case 0, 24: "12 AM"
        case 12: "Noon"
        case ..<12: "\(hour) AM"
        default: "\(hour - 12) PM"
        }
    }
}

/// The sessions of one day.
private struct DayBlocks: View {
    private static let gap: CGFloat = 6

    let day: Date
    let now: Date
    let scale: DayScale
    let width: CGFloat
    @Environment(AppModel.self) private var app

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(app.timelineBlocks(on: day, scale: scale)) { button($0) }
        }
        .frame(width: width, height: scale.height, alignment: .topLeading)
    }

    private func button(_ block: TimelineBlock) -> some View {
        let columns = CGFloat(block.columns)
        let blockWidth = (width - Self.gap * (columns - 1)) / columns
        let span = scale.span(of: block, on: day)
        let height = span.upperBound - span.lowerBound
        // A race that goes past midnight is on two days, each with its own picture.
        let place = "timeline-\(block.id)-\(RaceTime.dayNumber(day))"
        let track = BlockLabel.showsPicture(block, height: height) ? block.weekend.trackKey(in: place) : nil
        return Button {
            if block.isRace {
                app.open(block.weekend, from: track)
            } else {
                app.shell.push(.race(weekendID: block.weekend.id), from: track)
            }
        } label: {
            BlockLabel(
                block: block, day: day, width: blockWidth, height: height,
                runsOffTop: RaceTime.hour(of: block.start, on: day) < 0,
                runsOffBottom: RaceTime.hour(of: block.end, on: day) > 24,
                now: now, trackKey: track
            )
        }
        .buttonStyle(.pressable)
        .offset(x: CGFloat(block.column) * (blockWidth + Self.gap), y: span.lowerBound)
    }
}

private struct NowLine: View {
    let now: Date

    var body: some View {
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
        VStack(alignment: .leading, spacing: 0) {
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
            }
            // Stays in sight while a long block scrolls by, until it reaches the status.
            .visualEffect { [height] content, geometry in
                let hidden = geometry.bounds(of: .scrollView)?.minY ?? 0
                let room = height - geometry.size.height - 64
                return content.offset(y: min(max(0, hidden + 12), max(0, room)))
            }
            Spacer(minLength: 0)
            HStack(spacing: 7) {
                if live != nil { PulsingDot(color: weekend.series.onColor, size: 7) }
                ViewThatFits(in: .horizontal) {
                    Text(status)
                    // A narrow session has no room for its time, but it is on the timeline anyway.
                    if !block.isRace { Text(block.label) }
                    Text(status).font(.footnote.weight(.semibold)).minimumScaleFactor(0.7)
                }
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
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
                // In the middle of the block, or as close to it as fits on the screen.
                .visualEffect { [height] content, geometry in
                    let screen = geometry.bounds(of: .scrollView) ?? CGRect(origin: .zero, size: geometry.size)
                    let margin = (height - geometry.size.height) / 2
                    let fromBottom = min(0, screen.maxY - 150 - geometry.size.height)
                    let shift = min(max(max(screen.minY + 60, fromBottom), -margin + 70), max(0, margin - 40))
                    // Makes way for the name at the end of a block, where both no longer fit.
                    let overlap = max(-margin, screen.minY) + 60 - shift - max(0, 60 - margin)
                    return content.offset(y: shift).opacity(1 - min(max(overlap / 50, 0), 1))
                }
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
