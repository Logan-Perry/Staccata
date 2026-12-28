//
//  RaceActivityWidget.swift
//  StaccataWidgets
//

import ActivityKit
import SwiftUI
import WidgetKit

/// The Live Activity: on the Lock Screen, in the Dynamic Island, in StandBy and on Apple Watch.
struct RaceActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RaceActivityAttributes.self) { context in
            RaceActivityLockScreen(races: context.state.races, isStale: context.isStale)
                .environment(\.seriesPalette, context.state.palette)
        } dynamicIsland: { context in
            let race = context.state.races.first
            let isStale = context.isStale
            let palette = context.state.palette
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    if let race {
                        IslandTitle(race: race, isStale: isStale)
                            .padding(.leading, 6)
                            .environment(\.seriesPalette, palette)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let race { IslandPicture(race: race).padding(.trailing, 2).environment(\.seriesPalette, palette) }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if let race { IslandBottom(race: race).padding(.horizontal, 6).environment(\.seriesPalette, palette) }
                }
            } compactLeading: {
                if let race { IslandLeading(race: race).environment(\.seriesPalette, palette) }
            } compactTrailing: {
                if let race { IslandTrailing(race: race, isStale: isStale).environment(\.seriesPalette, palette) }
            } minimal: {
                if let race { IslandMinimal(race: race, isStale: isStale).environment(\.seriesPalette, palette) }
            }
            .widgetURL(race?.link)
            .keylineTint(race.map { Color(palette.color(of: $0.series).readable(on: .black, ratio: 3)) })
        }
        .supplementalActivityFamilies([.small])
    }
}

// MARK: - Expanded

/// The text and the picture beside the camera. Both get the same height, so their middles are on one line.
private struct IslandRow: ViewModifier {
    @ScaledMetric(relativeTo: .title2) private var height = 48.0

    func body(content: Content) -> some View {
        content.frame(height: height)
    }
}

/// A title with a line under it. There is less room than on the Lock Screen, so the words are shorter.
private struct IslandTitle: View {
    let race: ActivityRace
    let isStale: Bool
    @ScaledMetric(relativeTo: .title) private var timerWidth = 96.0

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            switch race.phase {
            case .countdown(let until):
                // Without a width the timer asks for the whole island.
                StartTimer(until: until).font(.title.bold()).frame(width: timerWidth, alignment: .leading)
                second("until \(race.name) starts")
            case .racing:
                title(race.name)
                if race.isSafetyCar, !isStale {
                    // Beside the name it would cut the name off.
                    HStack(spacing: 6) {
                        second(race.shortProgress)
                        SafetyCarLabel(text: "Safety")
                    }
                } else {
                    second(race.progress)
                }
            case .finished:
                title(race.isHidden ? race.name : race.finish)
                second(race.isHidden ? race.progress : race.title)
            }
        }
        .foregroundStyle(.white)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .modifier(IslandRow())
        // The camera leaves no room for more.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .combine)
    }

    private func title(_ text: String) -> some View { Text(text).font(.title2.weight(.semibold)) }

    private func second(_ text: String) -> some View {
        Text(isStale ? "Open Staccata" : text)
            .font(.subheadline)
            .monospacedDigit()
            .foregroundStyle(Color(.inkSecondary))
    }
}

private struct IslandPicture: View {
    let race: ActivityRace

    var body: some View {
        Group {
            if race.phase == .finished {
                WidgetHelmet(series: race.series, width: 80)
            } else {
                // Every track is drawn a little above the middle of its picture, to leave room for its shadow.
                WidgetTrack(circuit: race.circuitImage, size: .small, width: 88).offset(y: 1)
            }
        }
        // Higher than the text, and reaching over the row by the same amount at both ends.
        .modifier(IslandRow())
        // The camera leaves no room for more.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

private struct IslandBottom: View {
    let race: ActivityRace

    var body: some View {
        if case .countdown = race.phase {
            // Keeps the island high enough for its round corners.
            Color.clear.frame(height: 6)
        } else {
            VStack(spacing: 10) {
                if race.phase == .racing { RaceBar(race: race) }
                ViewThatFits(in: .horizontal) {
                    FirstThree(race: race)
                    FirstThree(race: race, fit: ActivityFit(cars: 2))
                    FirstThree(race: race, fit: ActivityFit(cars: 1))
                }
            }
            .padding(.top, race.phase == .finished ? 10 : 0)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }
}

// MARK: - Compact and minimal

private struct IslandLeading: View {
    let race: ActivityRace

    var body: some View {
        IslandWidth { isLimited in
            WidgetTrack(circuit: race.circuitImage, size: .mini, width: isLimited ? 28 : 44)
        }
        .accessibilityHidden(true)
    }
}

private struct IslandTrailing: View {
    let race: ActivityRace
    let isStale: Bool

    var body: some View {
        IslandWidth { isLimited in
            label(isLimited)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    @ViewBuilder
    private func label(_ isLimited: Bool) -> some View {
        if case .countdown(let until) = race.phase {
            // The timer asks for all the width there is.
            StartTimer(until: until)
                .multilineTextAlignment(.trailing)
                .minimumScaleFactor(0.7)
                .frame(width: isLimited ? 32 : 46)
                .foregroundStyle(.white)
        } else if isStale {
            Image(systemName: "pause.fill")
                .foregroundStyle(Color(.inkSecondary))
                .accessibilityLabel("\(race.name). Open Staccata to continue")
        } else {
            Text(text(isLimited))
                .foregroundStyle(
                    race.isSafetyCar ? AnyShapeStyle(Color(.safetyCar)) : race.isHidden ? AnyShapeStyle(.white) : AnyShapeStyle(race.series.islandColor)
                )
                .accessibilityLabel(race.spoken)
        }
    }

    private func text(_ isLimited: Bool) -> String {
        if race.phase == .finished { return isLimited ? "End" : "Finish" }
        if isLimited { return race.number }
        return race.isSafetyCar ? "Safety" : race.shortProgress
    }
}

/// The lap in a ring that fills up.
private struct IslandMinimal: View {
    let race: ActivityRace
    let isStale: Bool

    var body: some View {
        let color = isStale ? AnyShapeStyle(Color(.inkSecondary))
            : race.isSafetyCar ? AnyShapeStyle(Color(.safetyCar)) : AnyShapeStyle(race.series.islandColor)
        ZStack {
            Circle().stroke(color.opacity(0.35), lineWidth: 3)
            Circle()
                .trim(from: 0, to: isCountdown ? 0 : race.done)
                .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
            center
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(4)
        }
        .padding(1.5)
        .dynamicTypeSize(...DynamicTypeSize.large)
    }

    private var isCountdown: Bool { if case .countdown = race.phase { true } else { false } }

    @ViewBuilder
    private var center: some View {
        if case .countdown(let until) = race.phase {
            StartTimer(until: until).multilineTextAlignment(.center)
        } else if race.phase == .finished {
            Image(systemName: "flag.checkered").accessibilityLabel(race.spoken)
        } else {
            Text(race.number).accessibilityLabel(race.spoken)
        }
    }
}

/// Tells whether the island is narrower than usual, which only newer systems know.
private struct IslandWidth<Content: View>: View {
    @ViewBuilder let content: (Bool) -> Content

    var body: some View {
        if #available(iOS 27, *) { Reader(content: content) } else { content(false) }
    }

    @available(iOS 27, *)
    private struct Reader: View {
        let content: (Bool) -> Content
        @Environment(\.isDynamicIslandLimitedInWidth) private var isLimited

        var body: some View { content(isLimited) }
    }
}
