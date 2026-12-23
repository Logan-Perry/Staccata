//
//  ResultView.swift
//  Staccata
//

import SwiftUI
import UIKit

/// One finished race: the winner, the gaps at the flag and the finishing order.
///
/// The first time, all of it waits behind a button. Then the winner's number drops in and lands.
struct ResultView: View {
    let result: RaceResult
    @Environment(AppModel.self) private var app

    private enum Stage: Equatable {
        /// The number is falling, then the winner's name comes in, then the rest of the page.
        case hidden, falling, landed, complete
    }

    @State private var reveal: Stage = .complete
    @State private var landings = 0
    @State private var impact = UIImpactFeedbackGenerator(style: .heavy)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var stage: Stage { app.privacy.hides(result.id) ? .hidden : reveal }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                MarkHeader(series: result.series, line: "\(result.seriesLabel), \(result.date)", title: result.title)
                    .zIndex(1)
                number
                    .padding(.top, -39)
                    // Falls in front of the title.
                    .zIndex(2)
                winner
                    .padding(.top, -3)
                if stage == .landed || stage == .complete {
                    Group {
                        if let gaps = result.knownGaps { FlagCard(result: result, gaps: gaps).padding(.top, 20) }
                        SectionHeading(title: result.listTitle, top: 28)
                        FinishersCard(result: result)
                        if let retired = result.didNotFinish, !retired.isEmpty {
                            SectionHeading(title: "Did not finish", top: 28)
                            Text(retired)
                                .font(.body)
                                .lineSpacing(3)
                                .foregroundStyle(Color(.inkSecondary))
                                .padding(.horizontal, Theme.textMargin)
                        }
                    }
                    .opacity(stage == .complete ? 1 : 0)
                    .accessibilityHidden(stage != .complete)
                }
            }
            .padding(.bottom, 24)
            .pageBackground()
        }
        .tabBarExpandsAtTop()
        .background(Color(.appBackground))
        .scrolledTitle(result.tileTitle, subtitle: stage != .complete ? result.date : "\(result.tileWinner) won")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                RaceShareLink(title: result.title, url: nil, label: "Share this result")
            }
        }
    }

    // MARK: The reveal

    /// A glow where the number will be, and the number itself, which starts out large and close.
    /// The glow is the same for every winner, because even a very blurred number can be read.
    private var number: some View {
        let isHidden = stage == .hidden
        return ZStack {
            EllipticalGradient(
                colors: [result.series.color.opacity(0.5), result.series.color.opacity(0.18), .clear],
                endRadiusFraction: 0.44
            )
            .opacity(stage == .landed || stage == .complete ? 0 : 1)
            picture
                // Not quite zero, so the picture is loaded before it has to move.
                .animation(.easeOut(duration: 0.12)) { $0.opacity(isHidden ? 0.001 : 1) }
                .scaleEffect(isHidden && !reduceMotion ? 2.3 : 1)
                .keyframeAnimator(initialValue: 1.0, trigger: landings) { content, scale in
                    content.scaleEffect(scale)
                } keyframes: { _ in
                    // Gives a little under its own weight.
                    CubicKeyframe(reduceMotion ? 1 : 0.94, duration: 0.06)
                    SpringKeyframe(1, duration: 0.4, spring: .init(response: 0.28, dampingRatio: 0.55))
                }
        }
        .accessibilityHidden(true)
    }

    private var picture: some View {
        Image(result.numberImage)
            .resizable()
            .aspectRatio(4 / 3, contentMode: .fit)
    }

    private func revealResult() {
        impact.prepare()
        let fall = reduceMotion ? 0.2 : 0.3
        // Speeds up all the way down, so it stops hard.
        withAnimation(reduceMotion ? .easeOut(duration: fall) : .easeIn(duration: fall)) {
            reveal = .falling
            app.privacy.reveal(result.id)
        }
        Task {
            // An animation's own completion comes too late to feel like the hit.
            try? await Task.sleep(for: .seconds(fall))
            impact.impactOccurred(intensity: 0.9)
            landings += 1
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { reveal = .landed }
            AccessibilityNotification.Announcement("Winner, \(result.winner), \(result.winnerDetail)").post()
            try? await Task.sleep(for: .seconds(0.3))
            withAnimation(.easeOut(duration: 0.45)) { reveal = .complete }
        }
    }

    private var winner: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Winner")
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
            ZStack(alignment: .topLeading) {
                // Keeps the space while hidden, so nothing moves when the name comes in.
                winnerName.hidden()
                switch stage {
                case .hidden:
                    Button(action: revealResult) {
                        MainButtonLabel(title: "Reveal Result", systemImage: "eye", isDone: false)
                    }
                    .buttonStyle(.pressable)
                    // As wide as the cards, which stick out further than the text.
                    .padding(.horizontal, Theme.margin - Theme.textMargin)
                    .padding(.top, 10)
                    .transition(.opacity.animation(.easeOut(duration: 0.12)))
                    .accessibilityHint("Shows who won \(result.title)")
                case .falling:
                    EmptyView()
                case .landed, .complete:
                    winnerName
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 14)))
                }
            }
        }
        .padding(.horizontal, Theme.textMargin)
        .accessibilityElement(children: stage == .hidden ? .contain : .combine)
    }

    private var winnerName: some View {
        VStack(alignment: .leading, spacing: 0) {
            HeroText(result.winner)
                .foregroundStyle(Color(.ink))
            Text(result.winnerDetail)
                .font(.body)
                .foregroundStyle(Color(.inkSecondary))
        }
    }
}

private struct FlagCard: View {
    let result: RaceResult
    let gaps: [Double]

    private static let words = ["zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]

    /// "All 15 within 49.2s", with small numbers as words.
    private var spread: String {
        let count = gaps.count < Self.words.count ? Self.words[gaps.count] : "\(gaps.count)"
        return "All \(count) within \(GapText.length(gaps.max() ?? 0))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 19) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) { title; Spacer(minLength: 12); detail }
                VStack(alignment: .leading, spacing: 2) { title; detail }
            }
            GapSticks(
                gaps: gaps,
                style: .init(
                    firstHeight: 34, podiumHeight: 26, otherHeight: 16,
                    firstColor: result.series.color, podiumColor: result.series.color,
                    otherColor: Color(.inkTertiary), baseline: Color(.hairline)
                )
            )
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 18)
        .cardBackground(radius: 30)
        .padding(.horizontal, Theme.margin)
        .accessibilityElement(children: .combine)
    }

    private var title: some View {
        Text("At the flag").font(.headline).foregroundStyle(Color(.ink))
    }

    private var detail: some View {
        Text(spread).font(.subheadline).monospacedDigit().foregroundStyle(Color(.inkSecondary))
    }
}

private struct FinishersCard: View {
    let result: RaceResult
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            ForEach(result.finishers) { finisher in
                if finisher != result.finishers.first { Hairline().padding(.leading, 40) }
                row(finisher)
            }
        }
        .padding(.leading, 20)
        .padding(.trailing, 18)
        .padding(.vertical, 4)
        .cardBackground(radius: 30)
        .padding(.horizontal, Theme.margin)
    }

    private func row(_ finisher: Finisher) -> some View {
        HStack(spacing: 0) {
            Text("\(finisher.position)")
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .padding(.trailing, 8)
                .frame(minWidth: 40, alignment: .leading)
            VStack(alignment: .leading, spacing: 1) {
                Text(finisher.name).font(.headline)
                Text(finisher.team)
                    .font(.footnote)
                    .foregroundStyle(Color(.inkSecondary))
                if typeSize.isAccessibilitySize { value(finisher) }
            }
            Spacer(minLength: 8)
            if !typeSize.isAccessibilitySize { value(finisher) }
        }
        .foregroundStyle(Color(.ink))
        .padding(.vertical, 4)
        .frame(minHeight: 57.5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenText(finisher))
    }

    /// The winning time or laps for first place, and the gap for the rest when it is known.
    private func valueText(_ finisher: Finisher) -> String? {
        finisher.position == 1 ? result.winningTime : finisher.gapSeconds.map(GapText.gap)
    }

    @ViewBuilder
    private func value(_ finisher: Finisher) -> some View {
        if let text = valueText(finisher) {
            Text(text)
                .font(.body.weight(.medium))
                .monospacedDigit()
        }
    }

    private func spokenText(_ finisher: Finisher) -> String {
        let start = "Position \(finisher.position), \(finisher.name), \(finisher.team)"
        return valueText(finisher).map { "\(start), \($0)" } ?? start
    }
}

#if DEBUG
#Preview("Monaco, light") { PreviewApp(tab: .results, route: .result(id: "monaco")) }
#Preview("Monaco, dark") { PreviewApp(tab: .results, route: .result(id: "monaco")).preferredColorScheme(.dark) }
#Preview("Unknown gaps") { PreviewApp(tab: .results, route: .result(id: "gate")) }
#Preview("Hidden") { PreviewApp(tab: .results, route: .result(id: "monaco")) { $0.privacy.isHiding = true } }
#Preview("Largest text") { PreviewApp(tab: .results, route: .result(id: "monaco")).dynamicTypeSize(.accessibility5) }
#endif
