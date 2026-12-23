//
//  DayTimeline.swift
//  Staccata
//

import SwiftUI

/// One block on the timeline.
struct TimelineBlock: Identifiable, Hashable {
    let id: String
    let weekend: RaceWeekend
    /// `nil` for a race.
    let sessionLabel: String?
    let start: Date
    let end: Date
    /// Which column the block sits in, and how many share the width.
    var column = 0
    var columns = 1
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
                    sessionLabel: session.kind == .race ? nil : session.kind.label,
                    start: session.start,
                    // Only the main race has a known length. An hour stands in for the rest.
                    end: isMain ? weekend.raceEnd : session.start.addingTimeInterval(3600)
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
            let taken = Set(group.filter { $0.end > block.start }.map(\.column))
            block.column = (0...group.count).first { !taken.contains($0) } ?? 0
            group.append(block)
            groupEnd = max(groupEnd, block.end)
        }
        closeGroup()
        return placed
    }
}

/// Today, hour by hour.
struct DayTimeline: View {
    static let hourHeight: CGFloat = 70
    private static let firstLine: CGFloat = 14
    private static let left: CGFloat = 58
    private static let gap: CGFloat = 6

    let day: Date
    let now: Date
    let blocks: [TimelineBlock]
    @Environment(AppModel.self) private var app

    /// 8 AM, or earlier when a race starts earlier today.
    private var firstHour: Int {
        let starts = blocks.map { hour($0.start) }.filter { $0 >= 0 }
        return min(8, Int((starts.min() ?? 8).rounded(.down)))
    }

    /// One line after the last race.
    private var lastHour: Int {
        let end = blocks.map { min(24, hour($0.end)) }.max() ?? 18
        return max(firstHour + 2, Int(end.rounded(.down)) + 1)
    }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .topLeading) {
                hourLines
                ForEach(blocks) { block in
                    button(block, width: width - Self.left - Theme.margin)
                }
                nowLine
            }
        }
        .frame(height: CGFloat(lastHour - firstHour) * Self.hourHeight + Self.firstLine + 16)
    }

    private func hour(_ date: Date) -> Double { RaceTime.hour(of: date, on: day) }

    private func y(_ hour: Double) -> CGFloat {
        (hour - Double(firstHour)) * Self.hourHeight + Self.firstLine
    }

    private var hourLines: some View {
        ForEach(firstHour...lastHour, id: \.self) { hour in
            HStack(spacing: 10) {
                Text(Self.label(hour))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 48, alignment: .trailing)
                    // The time pill covers this label.
                    .opacity(abs(y(Double(hour)) - y(self.hour(now))) < 24 ? 0 : 1)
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
        let height = max(44, y(min(24, hour(block.end))) - 3 - top)
        return Button {
            if block.sessionLabel == nil {
                app.open(block.weekend)
            } else {
                app.shell.push(.race(weekendID: block.weekend.id))
            }
        } label: {
            BlockLabel(block: block, width: blockWidth, height: height, runsOffTop: beganEarlier, now: now)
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
    let width: CGFloat
    let height: CGFloat
    let runsOffTop: Bool
    let now: Date
    @Environment(AppModel.self) private var app

    private var weekend: RaceWeekend { block.weekend }
    private var isWide: Bool { block.columns == 1 }
    private var live: LiveSnapshot? {
        block.sessionLabel == nil && app.isLive(weekend) ? app.live.snapshot(weekend.id) : nil
    }

    private var shape: UnevenRoundedRectangle {
        let top: CGFloat = runsOffTop ? 0 : 24
        return UnevenRoundedRectangle(
            topLeadingRadius: top, bottomLeadingRadius: 24, bottomTrailingRadius: 24, topTrailingRadius: top, style: .continuous
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(isWide ? weekend.title : weekend.shortTitle)
                .font(isWide ? .title2.bold() : .headline)
                .lineLimit(isWide && height > 150 ? 2 : 1)
                .minimumScaleFactor(0.7)
            if isWide, height > 100 {
                Text(subtitle)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            if height > 64 {
                HStack(spacing: 7) {
                    if live != nil { PulsingDot(color: weekend.series.onColor, size: 7) }
                    Text(status)
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
        }
        // A block is as tall as its time span, so text stops growing before it spills out.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .multilineTextAlignment(.leading)
        .foregroundStyle(weekend.series.onColor)
        .padding(.horizontal, isWide ? 18 : 14)
        .padding(.top, isWide ? 14 : 10)
        .padding(.bottom, isWide ? 15 : 11)
        .frame(width: width, height: height, alignment: .topLeading)
        .background { picture }
        .background(weekend.series.color)
        .clipShape(shape)
        .lightRim(in: shape)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(weekend.title), \(isWide ? subtitle + ", " : "")\(status)")
    }

    @ViewBuilder
    private var picture: some View {
        if let image = weekend.circuitImage, height >= (isWide ? 280 : 170) {
            CircuitPicture(name: image, series: weekend.series, width: isWide ? width + 4 : width - 3)
        }
    }

    private var subtitle: String {
        let time = weekend.raceEndIsKnown && block.sessionLabel == nil
            ? "Until \(RaceTime.time(block.end))"
            : "From \(RaceTime.time(block.start))"
        guard let watch = weekend.watch else { return time }
        return "\(time), on \(watch.name)"
    }

    private var status: String {
        if let live { return live.progress }
        if let label = block.sessionLabel { return label }
        if block.end <= now { return "Finished" }
        if block.start <= now { return "On now" }
        return "Starts in \(RaceTime.countdown(from: now, to: block.start))"
    }
}
