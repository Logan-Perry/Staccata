//
//  ResultView.swift
//  Staccata
//

import SwiftUI

/// One finished race: the winner, the gaps at the flag and the finishing order.
struct ResultView: View {
    let result: RaceResult
    @Environment(AppModel.self) private var app

    private var isHidden: Bool { app.privacy.hides(result.id) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                MarkHeader(series: result.series, line: "\(result.seriesLabel), \(result.date)", title: result.title)
                    .zIndex(1)
                Image(result.numberImage)
                    .resizable()
                    .aspectRatio(4 / 3, contentMode: .fit)
                    .blur(radius: isHidden ? 34 : 0)
                    .opacity(isHidden ? 0.6 : 1)
                    .accessibilityHidden(true)
                    .padding(.top, -39)
                winner
                    .padding(.top, -3)
                if !isHidden {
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
                    .transition(.opacity)
                }
            }
            .padding(.bottom, 24)
            .pageBackground()
        }
        .tabBarExpandsAtTop()
        .background(Color(.appBackground))
        .scrolledTitle(result.tileTitle, subtitle: isHidden ? result.date : "\(result.tileWinner) won")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                RaceShareLink(title: result.title, url: nil, label: "Share this result")
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: isHidden) { _, isHidden in
            !isHidden && app.privacy.isHiding
        }
    }

    private var winner: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Winner")
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
            if isHidden {
                Button {
                    withAnimation(.easeInOut(duration: 0.35)) { app.privacy.reveal(result.id) }
                } label: {
                    ShowPill(isOnPage: true)
                }
                .buttonStyle(.pressable)
                .padding(.top, 4)
                .accessibilityLabel("\(result.tileTitle), result hidden. Show")
            } else {
                HeroText(result.winner)
                    .foregroundStyle(Color(.ink))
                Text(result.winnerDetail)
                    .font(.body)
                    .foregroundStyle(Color(.inkSecondary))
            }
        }
        .padding(.horizontal, Theme.textMargin)
        .accessibilityElement(children: isHidden ? .contain : .combine)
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
