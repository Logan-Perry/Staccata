//
//  ResultView.swift
//  Staccata
//

import SwiftUI
import UIKit

/// One finished race, told through the people who won it.
///
/// The first time, all of it waits behind a button. Then the winner's helmet drops in and lands.
struct ResultView: View {
    let result: RaceResult
    @Environment(AppModel.self) private var app

    private enum Stage: Equatable {
        /// The helmet is falling, then the winner's name comes in, then the rest of the page.
        case hidden, falling, landed, complete
    }

    @State private var reveal: Stage = .complete
    @State private var landings = 0
    @State private var impact = UIImpactFeedbackGenerator(style: .heavy)
    @State private var scroll = TodayScroll()
    @State private var position = ScrollPosition(edge: .top)
    /// Measured, because the text at the top grows with the text size.
    @State private var headerHeight = Self.headerMinHeight
    /// Where the "Leaderboard" title is on the page.
    @State private var leaderboardTop: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The text at the top is at least this high, so the helmet sits at the same height in every race.
    private static let headerMinHeight: CGFloat = 90
    /// From the text at the top down to the middle of the helmet, and to the next heading.
    private static let helmetMiddle: CGFloat = 106
    private static let helmetSpace: CGFloat = 238

    private var stage: Stage { app.privacy.hides(result.id) ? .hidden : reveal }
    private var isNamed: Bool { stage == .landed || stage == .complete }
    private var helmet: WinnerHelmet { WinnerHelmet(series: result.series, drivers: result.driversInCar) }

    var body: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, 500)
            page
                .overlay(alignment: .top) {
                    if !typeSize.isAccessibilitySize {
                        docked(safeTop: proxy.safeAreaInsets.top, width: width)
                    }
                }
        }
        .background(Color(.appBackground).ignoresSafeArea())
        // Only names the race, also for the back button of a page on top. The winner stays out of it.
        .navigationTitle(result.tileTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        // Keeps both in step, so nothing of the result shows for a moment when the reveal starts.
        .onChange(of: app.privacy.hides(result.id), initial: true) { _, hides in
            if hides { reveal = .hidden } else if reveal == .hidden { reveal = .complete }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                RaceShareLink(title: result.title, url: nil, label: "Share this result")
            }
        }
    }

    // MARK: The page

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                helmetPlace
                if stage == .hidden {
                    revealButton
                } else if isNamed {
                    sections
                        .opacity(stage == .complete ? 1 : 0)
                        .accessibilityHidden(stage != .complete)
                }
            }
            .coordinateSpace(.named("result"))
            .padding(.bottom, 24)
            .pageBackground()
        }
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top
        } action: { _, y in
            scroll.update(y)
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
        .scrollPosition($position)
        .tabBarExpandsAtTop()
    }

    private var header: some View {
        ZStack(alignment: .topLeading) {
            if isNamed {
                ResultHeader(name: result.winnerName, line: result.winLine, detail: result.winDetail)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 14)))
            } else {
                ResultHeader(name: result.title, line: result.seriesLabel, detail: result.date)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: Self.headerMinHeight, alignment: .topLeading)
        .padding(.horizontal, Theme.textMargin)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isNamed ? spokenWinner : "\(result.title), \(result.seriesLabel), \(result.date)")
        .accessibilityAddTraits(.isHeader)
    }

    /// "Kimi Antonelli, won the Monaco Grand Prix, Mercedes, June 7"
    private var spokenWinner: String {
        "\(result.winnerName), \(result.winLine.prefix(1).lowercased() + result.winLine.dropFirst()), \(result.winDetail)"
    }

    /// The space that the helmet rests in. With large text it is part of the page, and otherwise drawn on top.
    private var helmetPlace: some View {
        Color.clear
            .frame(height: Self.helmetSpace)
            .overlay {
                GeometryReader { proxy in
                    ZStack {
                        glow
                        if typeSize.isAccessibilitySize { fallingHelmet }
                    }
                    .position(x: proxy.size.width / 2, y: Self.helmetMiddle)
                }
            }
            .accessibilityHidden(true)
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionHeading(title: result.driversInCar > 1 ? "How they won" : "How he won", top: 0, bottom: 4)
            ResultReasons(reasons: result.reasons)
            SectionHeading(title: "Leaderboard", top: 34, bottom: 4)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("result")).minY } action: { leaderboardTop = $0 + 34 }
            Leaderboard(result: result) {
                // The title goes just under the small bar, unless it is still on the screen.
                if scroll.y > leaderboardTop { position.scrollTo(y: leaderboardTop - 14) }
            }
            if !result.facts.isEmpty {
                SectionHeading(title: "At a glance", top: 34, bottom: 12)
                ResultFacts(facts: result.facts)
            }
            if !result.story.isEmpty {
                SectionHeading(title: "How it happened", top: 34, bottom: 4)
                ResultStory(moments: result.story)
            }
            if let title = result.pointsTitle, !result.pointsAfter.isEmpty {
                SectionHeading(title: title, actionTitle: "Standings", actionWeight: .regular, top: 34, bottom: 4) {
                    app.shell.showStandings(result.series)
                }
                ResultPoints(series: result.series, rows: result.pointsAfter)
            }
        }
    }

    // MARK: Scrolling

    /// The helmet, and the small bar it ends up in.
    private func docked(safeTop: CGFloat, width: CGFloat) -> some View {
        let dock = HeroDock.pushedPage(
            safeTop: safeTop, width: width, size: helmet.box.size,
            pictureSpaceTop: headerHeight, middle: Self.helmetMiddle, textTop: Self.helmetSpace + 3
        )
        return DockedHero(
            // Ends before the share button.
            dock: dock, scroll: scroll, width: width, trailing: 68,
            id: result.id, title: result.barTitle, detail: result.barDetail, showsBar: stage == .complete
        ) {
            withAnimation(.smooth(duration: 0.45)) { position.scrollTo(edge: .top) }
        } picture: {
            fallingHelmet
        }
    }

    // MARK: The reveal

    /// Where the helmet will be. The same for every winner of a series.
    private var glow: some View {
        EllipticalGradient(
            colors: [result.series.color.opacity(0.5), result.series.color.opacity(0.18), .clear],
            endRadiusFraction: 0.44
        )
        .frame(width: 362, height: 272)
        .opacity(isNamed ? 0 : 1)
    }

    /// Starts out large and close, and then falls onto the page.
    private var fallingHelmet: some View {
        let isHidden = stage == .hidden
        return HelmetPicture(helmet: helmet)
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
            .accessibilityHidden(true)
    }

    private var revealButton: some View {
        Button(action: revealResult) {
            MainButtonLabel(title: "Reveal Result", systemImage: "eye", height: 50)
        }
        .buttonStyle(.pressable)
        .padding(.horizontal, Theme.margin)
        .padding(.top, 8)
        .transition(.opacity.animation(.easeOut(duration: 0.12)))
        .accessibilityHint("Shows who won \(result.title)")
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
            AccessibilityNotification.Announcement(spokenWinner).post()
            try? await Task.sleep(for: .seconds(0.3))
            withAnimation(.easeOut(duration: 0.45)) { reveal = .complete }
        }
    }
}

/// The helmets of the winning car. As large as what is drawn, with the shadow running over the edges.
private struct HelmetPicture: View {
    let helmet: WinnerHelmet

    var body: some View {
        let box = helmet.box
        Color.clear
            .frame(width: box.width, height: box.height)
            .overlay(alignment: .topLeading) {
                Image(helmet.imageName)
                    .resizable()
                    .frame(width: WinnerHelmet.pictureSize.width, height: WinnerHelmet.pictureSize.height)
                    .offset(x: -box.minX, y: -box.minY)
            }
    }
}

/// The large name and the two lines under it. A name that is too long takes two lines and the place of the last one.
private struct ResultHeader: View {
    let name: String
    let line: String
    let detail: String
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Keeps "and de Vries" together.
    private var unbrokenName: String {
        ["and", "de", "van", "der", "von", "di", "da"].reduce(name) {
            $0.replacingOccurrences(of: " \($1) ", with: " \($1)\u{00A0}")
        }
    }

    var body: some View {
        if typeSize.isAccessibilitySize {
            text(font: .largeTitle, showsDetail: true)
        } else {
            ViewThatFits(in: .horizontal) {
                text(font: .largeTitle, showsDetail: true).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                text(font: .title, showsDetail: false).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func text(font: Font, showsDetail: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(unbrokenName)
                .font(font.bold())
                .foregroundStyle(Color(.ink))
                .padding(.bottom, 2)
            Text(line)
                .font(.headline)
                .foregroundStyle(Color(.ink))
            if showsDetail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
            }
        }
        .multilineTextAlignment(.leading)
    }
}

#if DEBUG
#Preview("Monaco, light") { PreviewApp(tab: .results, route: .result(id: "monaco")) }
#Preview("Monaco, dark") { PreviewApp(tab: .results, route: .result(id: "monaco")).preferredColorScheme(.dark) }
#Preview("Three drivers") { PreviewApp(tab: .results, route: .result(id: "lemans")) }
#Preview("Two drivers") { PreviewApp(tab: .results, route: .result(id: "detroit")) }
#Preview("Hidden") { PreviewApp(tab: .results, route: .result(id: "monaco")) { $0.privacy.isHiding = true } }
#Preview("Largest text") { PreviewApp(tab: .results, route: .result(id: "monaco")).dynamicTypeSize(.accessibility5) }
#endif
