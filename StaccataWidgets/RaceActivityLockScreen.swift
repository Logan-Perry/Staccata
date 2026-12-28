//
//  RaceActivityLockScreen.swift
//  StaccataWidgets
//

import SwiftUI
import WidgetKit

/// The Live Activity on the Lock Screen, in StandBy and on Apple Watch.
struct RaceActivityLockScreen: View {
    let races: [ActivityRace]
    let isStale: Bool
    @Environment(\.activityFamily) private var family
    @Environment(\.isActivityFullscreen) private var isFullscreen
    @Environment(\.isLuminanceReduced) private var isDimmed

    /// Black in StandBy, on the always-on display and on Apple Watch.
    private var isBlack: Bool { isFullscreen || isDimmed || family == .small }

    var body: some View {
        if let first = races.first {
            Group {
                if family == .small {
                    SmallActivity(race: first, isStale: isStale)
                } else {
                    ActivityContentFitted(races: races, isStale: isStale)
                }
            }
            .modifier(OnBlack(isOn: isBlack))
            .activityBackgroundTint(isBlack ? .black : Color(.card))
            .widgetURL(first.link)
        }
    }
}

/// Light text, whatever the phone is set to. The colors are left alone otherwise.
private struct OnBlack: ViewModifier {
    let isOn: Bool

    func body(content: Content) -> some View {
        if isOn { content.environment(\.colorScheme, .dark) } else { content }
    }
}

/// Offers its content all the height iOS allows, and is then only as high as the content.
///
/// Without this the content is offered its own height, and rounding can make it just too high for that.
private struct HighestLayout: Layout {
    private static let highest: CGFloat = 160

    private func offer(_ width: CGFloat?) -> ProposedViewSize { ProposedViewSize(width: width, height: Self.highest) }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first?.sizeThatFits(offer(proposal.width)) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: offer(bounds.width))
    }
}

/// Takes the most detailed version that fits in the 160 points iOS allows.
struct ActivityContentFitted: View {
    let races: [ActivityRace]
    let isStale: Bool

    var body: some View {
        HighestLayout { fitted.frame(maxWidth: .infinity) }
    }

    @ViewBuilder
    private var fitted: some View {
        if let race = races.first, case .countdown(let until) = race.phase {
            // On the Lock Screen a timer asks for all the width there is, so it never seems to fit.
            CountdownContent(race: race, until: until, isStale: isStale).dynamicTypeSize(...DynamicTypeSize.accessibility3)
        } else {
            versions
        }
    }

    private var versions: some View {
        ViewThatFits(in: [.horizontal, .vertical]) {
            version(races, ActivityFit())
            version(races, ActivityFit(gaps: false))
            version(races, ActivityFit(gaps: false, track: false))
            // Larger text sizes only have room for one race, then for fewer cars.
            version(Array(races.prefix(1)), ActivityFit())
            version(Array(races.prefix(1)), ActivityFit(gaps: false))
            version(Array(races.prefix(1)), ActivityFit(gaps: false, track: false))
            version(Array(races.prefix(1)), ActivityFit(gaps: false, track: false, cars: 2))
            version(Array(races.prefix(1)), ActivityFit(gaps: false, track: false, cars: 1))
            version(Array(races.prefix(1)), ActivityFit(gaps: false, track: false, cars: 1))
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }

    @ViewBuilder
    private func version(_ races: [ActivityRace], _ fit: ActivityFit) -> some View {
        if let race = races.first {
            switch race.phase {
            case .countdown: EmptyView()
            case .finished: FinishContent(race: race, isStale: isStale, fit: fit)
            case .racing:
                if races.count > 1 {
                    TwoRacesContent(first: race, second: races[1], isStale: isStale, fit: fit)
                } else {
                    RaceContent(race: race, isStale: isStale, fit: fit)
                }
            }
        }
    }
}

// MARK: - Every state

private struct CountdownContent: View {
    let race: ActivityRace
    let until: Date
    let isStale: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 0) {
                StartTimer(until: until)
                    .font(.largeTitle.bold())
                    .foregroundStyle(Color(.ink))
                Text(isStale ? "Open Staccata to continue" : "until \(race.name) starts")
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
                    .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
            .frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize { WidgetTrack(circuit: race.circuitImage, size: .small, width: 110) }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(minHeight: 90)
    }
}

private struct RaceContent: View {
    let race: ActivityRace
    let isStale: Bool
    let fit: ActivityFit

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                RaceName(race: race, isStale: isStale)
                Spacer(minLength: 0)
                if fit.track { Color.clear.frame(width: 104, height: 1) }
            }
            RaceBar(race: race).padding(.top, 9)
            FirstThree(race: race, fit: fit).padding(.top, 12).frame(minHeight: fit.gaps ? 50 : nil)
        }
        .padding(.horizontal, 14)
        .padding(.top, 13)
        .padding(.bottom, 19)
        .overlay(alignment: .topTrailing) {
            // Reaches a little over the bar with its shadow.
            if fit.track {
                WidgetTrack(circuit: race.circuitImage, size: .small, width: 104).padding(.trailing, 12).padding(.top, 2)
            }
        }
    }
}

/// "Austria" with the lap under it.
struct RaceName: View {
    let race: ActivityRace
    let isStale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                Text(race.name).font(.title2.weight(.semibold)).foregroundStyle(Color(.ink)).lineLimit(1)
                if race.isSafetyCar { SafetyCarLabel() }
            }
            ProgressLine(race: race, isStale: isStale).font(.subheadline)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isStale ? "\(race.name). Open Staccata to continue" : race.spoken)
    }
}

private struct TwoRacesContent: View {
    let first: ActivityRace
    let second: ActivityRace
    let isStale: Bool
    let fit: ActivityFit

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(first.name).font(.title3.weight(.semibold)).foregroundStyle(Color(.ink)).lineLimit(1)
                if first.isSafetyCar { SafetyCarLabel() }
                Spacer(minLength: 0)
                ProgressLine(race: first, isStale: isStale).font(.subheadline)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(isStale ? "\(first.name). Open Staccata to continue" : first.spoken)
            RaceBar(race: first).padding(.top, 7)
            FirstThree(race: first, fit: fit).padding(.top, 11).frame(minHeight: fit.gaps ? 49 : nil)
            Hairline(color: Color(.solidHairline)).padding(.top, 10)
            if let link = second.link {
                Link(destination: link) { line }
            } else {
                line
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 14)
        .padding(.bottom, 18)
    }

    private var line: some View {
        HStack(spacing: 8) {
            Text(second.name).fontWeight(.semibold).foregroundStyle(Color(.ink))
            if let leads = second.leads { Text(leads) }
            Spacer(minLength: 0)
            // One line says it for both races.
            if !isStale { Text(second.progress).monospacedDigit() }
        }
        .font(.subheadline)
        .foregroundStyle(Color(.inkSecondary))
        .lineLimit(1)
        .padding(.top, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([second.spoken, second.leads].compactMap(\.self).joined(separator: ". "))
    }
}

private struct FinishContent: View {
    let race: ActivityRace
    let isStale: Bool
    let fit: ActivityFit

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(race.finish).font(.title2.weight(.semibold)).foregroundStyle(Color(.ink))
                Text(isStale ? "Open Staccata to continue" : race.title).font(.subheadline).foregroundStyle(Color(.inkSecondary))
            }
            .lineLimit(1)
            .accessibilityElement(children: .combine)
            .padding(.trailing, fit.track ? 112 : 0)
            FirstThree(race: race, fit: fit).padding(.top, fit.track ? 32 : 10)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.top, 13)
        .padding(.bottom, 15)
        .overlay(alignment: .topTrailing) {
            if fit.track { WidgetHelmet(paint: race.series.helmet, width: 118).padding(.trailing, 4).padding(.top, 2) }
        }
    }
}

// MARK: - Apple Watch and CarPlay

private struct SmallActivity: View {
    let race: ActivityRace
    let isStale: Bool

    var body: some View {
        HStack(spacing: 4) {
            VStack(alignment: .leading, spacing: 0) {
                switch race.phase {
                case .countdown(let until):
                    StartTimer(until: until).font(.title3.weight(.semibold)).foregroundStyle(Color(.ink))
                    second("until \(race.name) starts")
                case .racing:
                    Text(race.name).font(.title3.weight(.semibold)).foregroundStyle(Color(.ink))
                    second(race.isSafetyCar ? "Safety car" : race.progress)
                case .finished:
                    Text(race.finish).font(.title3.weight(.semibold)).foregroundStyle(Color(.ink))
                    second(race.title)
                }
            }
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, alignment: .leading)
            // The winner's name needs the room more. A larger picture shows as a gray box on the watch.
            if race.phase != .finished { WidgetTrack(circuit: race.circuitImage, size: .mini, width: 78) }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
    }

    private func second(_ text: String) -> some View {
        Text(isStale ? "Open Staccata" : text)
            .font(.subheadline)
            .monospacedDigit()
            .foregroundStyle(race.isSafetyCar && !isStale ? Color(.safetyCar) : Color(.inkSecondary))
            .lineLimit(race.phase == .racing ? 1 : 2)
    }
}
