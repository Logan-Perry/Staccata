//
//  TodayHeader.swift
//  Staccata
//

import SwiftUI

/// The race name, how far it is, and the three big rows. Opens the race.
struct TodayHeader: View {
    let weekend: RaceWeekend
    let rowHeight: CGFloat
    /// Fades the rows while scrolling. `nil` when they simply scroll away.
    let dock: HeroDock?
    let scroll: TodayScroll
    /// The height of everything above the rows.
    let onMeasure: (CGFloat) -> Void
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The line heights of the text styles, which the system draws a little tighter.
    @ScaledMetric(relativeTo: .title2) private var nameLine = 28.0
    @ScaledMetric(relativeTo: .subheadline) private var statusLine = 20.0

    /// VoiceOver's frames follow what is on the screen.
    @State private var infoHeight: CGFloat = 76

    private var isLarge: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        // Keeps the countdown right while the page is open.
        TimelineView(.everyMinute) { _ in
            let race = app.todayRace(weekend)
            Button {
                app.open(weekend)
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    info(race)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: {
                            infoHeight = $0
                            onMeasure($0)
                        }
                    rows(race)
                }
                .padding(.horizontal, Theme.textMargin)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityRepresentation { spokenParts(race) }
        }
    }

    private func info(_ race: TodayRace) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                Text(weekend.title)
                    .font(.title2.bold())
                    .foregroundStyle(Color(.ink))
                    .lineLimit(isLarge ? nil : 1)
                    .minimumScaleFactor(isLarge ? 1 : 0.6)
                    .frame(minHeight: nameLine)
                    .modifier(ClockFade(restsBelow: 4, dock: dock, scroll: scroll))
                status(race.status)
                    .frame(minHeight: statusLine)
                    .modifier(ClockFade(restsBelow: 4 + nameLine, dock: dock, scroll: scroll))
            }
            // The profile button sits here.
            .padding(.trailing, 64 - Theme.textMargin)
            Group {
                if let live = race.live {
                    ProgressTicks(
                        done: race.ticks.done, total: race.ticks.total, size: .today,
                        label: live.progress, color: weekend.series.tickColor
                    )
                } else {
                    Hairline().frame(height: ProgressTicks.Size.today.currentHeight)
                }
            }
            .modifier(ClockFade(restsBelow: 12 + nameLine + statusLine, dock: dock, scroll: scroll))
            .padding(.top, 8)
            .padding(.bottom, 7)
        }
        .multilineTextAlignment(.leading)
    }

    @ViewBuilder
    private func status(_ status: (main: String, rest: String)) -> some View {
        let main = Text(status.main).fontWeight(.semibold).foregroundStyle(Color(.ink))
        if isLarge {
            VStack(alignment: .leading, spacing: 0) {
                main
                Text(status.rest.prefix(1).uppercased() + status.rest.dropFirst()).foregroundStyle(Color(.inkSecondary))
            }
            .font(.subheadline)
        } else {
            Text("\(main)\(Text(", \(status.rest)").foregroundStyle(Color(.inkSecondary)))")
                .font(.subheadline)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private func rows(_ race: TodayRace) -> some View {
        VStack(alignment: .leading, spacing: isLarge ? 8 : 0) {
            ForEach(Array(race.rows.enumerated()), id: \.offset) { index, row in
                BigRow(row: row, isHidden: race.hidesOrder && race.live != nil)
                    .frame(height: isLarge ? nil : rowHeight)
                    .modifier(RowFade(index: index, dock: dock, scroll: scroll))
            }
        }
        // The track stays in place when a race has fewer lines.
        .frame(height: isLarge ? nil : rowHeight * 3, alignment: .top)
    }

    /// One item per line for VoiceOver, instead of one long sentence.
    private func spokenParts(_ race: TodayRace) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button("\(weekend.title). \(race.status.main), \(race.status.rest)") { app.open(weekend) }
                .frame(maxWidth: .infinity, minHeight: infoHeight, maxHeight: infoHeight)
                .accessibilityAddTraits(.isHeader)
            ForEach(race.rows, id: \.self) { row in
                Button(row.spoken) { app.open(weekend) }
                    .frame(maxWidth: .infinity, maxHeight: isLarge ? .infinity : rowHeight)
            }
        }
        .accessibilityHint(race.hint)
    }
}

private struct BigRow: View {
    let row: TodayRow
    let isHidden: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    label.fixedSize()
                    Spacer(minLength: 8)
                    value.fixedSize()
                }
                // Takes as many lines as it needs, or a long name would end in "…".
                VStack(alignment: .leading, spacing: 0) {
                    label
                    value
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            HStack(spacing: 0) {
                label
                Spacer(minLength: 8)
                value
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
        }
    }

    private var label: some View {
        HStack(spacing: 10) {
            if let position = row.position { PositionBall(position: position) }
            Text(row.label)
                .font(.title.bold())
                .foregroundStyle(Color(.ink))
                .blur(radius: isHidden ? 9 : 0)
        }
    }

    private var value: some View {
        Text(row.value)
            .font(.title3.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(Color(.inkSecondary))
            .blur(radius: isHidden ? 9 : 0)
    }
}

/// Reads the scroll position by itself, so the rest of the page stays as it is on every frame.
private struct RowFade: ViewModifier {
    let index: Int
    let dock: HeroDock?
    let scroll: TodayScroll

    func body(content: Content) -> some View {
        content.opacity(Double(dock?.rowOpacity(index, at: scroll.y) ?? 1))
    }
}

/// Fades the lines above the rows just before they slide under the clock.
private struct ClockFade: ViewModifier {
    /// Where the line rests, below the safe area.
    let restsBelow: CGFloat
    let dock: HeroDock?
    let scroll: TodayScroll

    func body(content: Content) -> some View {
        content.opacity(dock == nil ? 1 : min(1, max(0, Double(restsBelow - scroll.y + 12) / 12)))
    }
}
