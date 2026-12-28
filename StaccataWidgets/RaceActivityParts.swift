//
//  RaceActivityParts.swift
//  StaccataWidgets
//

import AppIntents
import SwiftUI

/// What there is room for. Gaps go first at larger text sizes, then the track.
struct ActivityFit {
    var gaps = true
    var track = true
    /// How many of the first three.
    var cars = 3
}

/// The time to the start. It counts by itself.
struct StartTimer: View {
    let until: Date

    var body: some View {
        Text(timerInterval: min(Date.now, until)...until, countsDown: true)
            .monospacedDigit()
            .lineLimit(1)
    }
}

/// "Lap 32 of 71", or what to do when there was no update for too long.
struct ProgressLine: View {
    let race: ActivityRace
    let isStale: Bool

    var body: some View {
        Text(isStale ? "Open Staccata to continue" : race.progress)
            .monospacedDigit()
            .foregroundStyle(Color(.inkSecondary))
            .lineLimit(1)
    }
}

struct SafetyCarLabel: View {
    var text = "Safety car"

    var body: some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color(.onSafetyCar))
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color(.safetyCar), in: .rect(cornerRadius: 7, style: .continuous))
    }
}

/// How much of the race is over, in the color of its series. The Lock Screen cuts see-through colors out of the card
/// and shows the wallpaper there, so everything on it is solid.
struct RaceBar: View {
    let race: ActivityRace

    var body: some View {
        Capsule()
            .fill(Color(.solidFill))
            .frame(height: 8)
            .overlay {
                GeometryReader { proxy in
                    Capsule()
                        .fill(race.isSafetyCar ? AnyShapeStyle(Color(.safetyCar)) : AnyShapeStyle(race.series.barColor))
                        .frame(width: max(8, proxy.size.width * race.done))
                }
            }
            .accessibilityHidden(true)
    }
}

/// The first three side by side, or that they are hidden.
struct FirstThree: View {
    let race: ActivityRace
    var fit = ActivityFit()

    var body: some View {
        if race.isHidden {
            HStack(spacing: 8) {
                Text("The order is hidden")
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button(intent: ShowOrderIntent(weekendID: race.id)) {
                    Text("Show")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(.ink))
                        .lineLimit(1)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 36)
                        .background(Color(.solidFill), in: .capsule)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Show the order of \(race.name)")
            }
        } else {
            HStack(spacing: 0) {
                ForEach(Array(race.top.prefix(fit.cars).enumerated()), id: \.offset) { index, car in
                    if index > 0 { Spacer(minLength: 6) }
                    HStack(spacing: 8) {
                        PositionBall(position: index + 1, size: 26)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(car.name)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color(.ink))
                            if fit.gaps {
                                Text(race.value(at: index))
                                    .font(.footnote)
                                    .monospacedDigit()
                                    .foregroundStyle(Color(.inkSecondary))
                            }
                        }
                        // A name is never cut in half.
                        .lineLimit(1)
                        .fixedSize()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(race.spokenCar(at: index))
                }
            }
        }
    }
}
