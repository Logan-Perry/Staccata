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
        } dynamicIsland: { context in
            let race = context.state.races.first
            let isStale = context.isStale
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    if let race {
                        IslandTitle(race: race, isStale: isStale)
                            .padding(.leading, 6)
                            .dynamicIsland(verticalPlacement: .belowIfTooWide)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let race { IslandPicture(race: race).padding(.trailing, 2) }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if let race { IslandBottom(race: race).padding(.horizontal, 6) }
                }
            } compactLeading: {
                if let race { IslandLeading(race: race) }
            } compactTrailing: {
                if let race { IslandTrailing(race: race, isStale: isStale) }
            } minimal: {
                if let race { IslandMinimal(race: race, isStale: isStale) }
            }
            .widgetURL(race?.link)
            .keylineTint(race?.series.color)
        }
        .supplementalActivityFamilies([.small])
    }
}

// MARK: - Expanded

private struct IslandTitle: View {
    let race: ActivityRace
    let isStale: Bool

    var body: some View {
        switch race.phase {
        case .countdown(let until):
            VStack(alignment: .leading, spacing: 0) {
                StartTimer(until: until).font(.title.bold()).foregroundStyle(.white)
                Text(isStale ? "Open Staccata to continue" : "until \(race.name) starts")
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
        case .racing:
            RaceName(race: race, isStale: isStale)
        case .finished:
            VStack(alignment: .leading, spacing: 2) {
                Text(race.finish).font(.title2.weight(.semibold)).foregroundStyle(.white)
                Text(isStale ? "Open Staccata to continue" : race.title).font(.subheadline).foregroundStyle(Color(.inkSecondary))
            }
            .lineLimit(1)
            .accessibilityElement(children: .combine)
        }
    }
}

private struct IslandPicture: View {
    let race: ActivityRace

    var body: some View {
        if race.phase == .finished {
            WidgetHelmet(paint: race.series.helmet, width: 80)
        } else {
            WidgetTrack(circuit: race.circuitImage, size: .small, width: 88)
        }
    }
}

private struct IslandBottom: View {
    let race: ActivityRace

    var body: some View {
        if case .countdown = race.phase {
            EmptyView()
        } else {
            VStack(spacing: 10) {
                if race.phase == .racing { RaceBar(race: race) }
                ViewThatFits(in: .horizontal) {
                    FirstThree(race: race)
                    FirstThree(race: race, fit: ActivityFit(cars: 2))
                    FirstThree(race: race, fit: ActivityFit(cars: 1))
                }
            }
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
                .foregroundStyle(race.isSafetyCar ? Color(.safetyCar) : race.isHidden ? .white : race.series.tickColor)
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
        let color = isStale ? Color(.inkSecondary) : race.isSafetyCar ? Color(.safetyCar) : race.series.tickColor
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
