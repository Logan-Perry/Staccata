//
//  ArticleView.swift
//  Staccata
//

import SwiftUI

/// One of Staccata's own stories.
struct ArticleView: View {
    let article: Article
    /// The white symbols and status bar only make sense over the picture.
    @State private var isOverHero = true
    @Environment(AppModel.self) private var app

    private var isSaved: Bool { app.reminders.savedStories.contains(article.id) }
    private var symbolColor: Color { isOverHero ? .white : Color(.ink) }

    var body: some View {
        // The picture starts at the top of the screen, under the bar, while the text still scrolls behind it.
        GeometryReader { proxy in
            page(topInset: proxy.safeAreaInsets.top)
        }
    }

    private func page(topInset: CGFloat) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ArticleHero(article: article)
                    .padding(.top, -topInset)
                Text(article.byline)
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
                    .padding(.horizontal, Theme.textMargin)
                    .padding(.top, 17)
                Text(article.intro)
                    .font(.title3.weight(.semibold))
                    .lineSpacing(4)
                    .foregroundStyle(Color(.ink))
                    .padding(.horizontal, Theme.textMargin)
                    .padding(.top, 22)
                    .padding(.bottom, 2)
                ForEach(Array(article.body.enumerated()), id: \.offset) { _, block in
                    ArticleBlockView(block: block)
                }
            }
            .padding(.bottom, 24)
            .pageBackground()
        }
        .scrollEdgeEffectStyle(.hard, for: .top)
        .scrollEdgeEffectHidden(isOverHero, for: .top)
        .background(Color(.appBackground))
        .onScrollGeometryChange(for: Bool.self) {
            $0.contentOffset.y + $0.contentInsets.top < 396
        } action: { _, isOver in
            withAnimation(.easeInOut(duration: 0.2)) { isOverHero = isOver }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(isOverHero ? .dark : nil, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    app.reminders.toggleStory(article.id)
                } label: {
                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(symbolColor)
                }
                .accessibilityLabel(isSaved ? "Saved" : "Save this story")
                ShareLink(item: article.title) {
                    Image(systemName: "square.and.arrow.up")
                        .fontWeight(.semibold)
                        .foregroundStyle(symbolColor)
                }
                .accessibilityLabel("Share this story")
            }
        }
        .sensoryFeedback(.success, trigger: isSaved) { _, isSaved in isSaved }
    }
}

private struct ArticleHero: View {
    let article: Article

    var body: some View {
        Text(article.title)
            .font(.largeTitle.bold())
            .foregroundStyle(.white)
            .frame(maxWidth: 320, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, Theme.textMargin)
            .padding(.top, 150)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, minHeight: 452, alignment: .bottomLeading)
            .background(alignment: .bottom) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                    .frame(height: 200)
            }
            .background(alignment: .top) {
                LinearGradient(colors: [.black.opacity(0.55), .clear], startPoint: .top, endPoint: .bottom)
                    .frame(height: 96)
            }
            .background { CroppedPicture(name: article.image, pictureSize: 570, offset: CGSize(width: -92, height: -188)) }
            .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 40, bottomTrailingRadius: 40, style: .continuous))
            // Pulling the page down shows more black, not a gap.
            .background(alignment: .top) {
                Color.black.frame(height: 800).offset(y: -799)
            }
    }
}

private struct ArticleBlockView: View {
    let block: ArticleBlock
    @Environment(AppModel.self) private var app

    var body: some View {
        switch block {
        case .paragraph(let text):
            Text(text)
                .font(.body)
                // Brings the system line height up to the design's 27.
                .lineSpacing(6.5)
                .foregroundStyle(Color(.ink))
                .padding(.horizontal, Theme.textMargin)
                .padding(.top, 22)
        case .heading(let text):
            Text(text)
                .font(.title2.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Theme.textMargin)
                .padding(.top, 32)
                // A paragraph brings its own space above.
                .padding(.bottom, -10)
        case .card(let points):
            PointsCard(points: points).padding(.top, 21)
        case .raceLink(let id):
            if let weekend = app.library.weekend(id) {
                RaceLinkCard(weekend: weekend).padding(.top, 20)
            }
        }
    }
}

private struct PointsCard: View {
    let points: [NumberedPoint]
    @ScaledMetric(relativeTo: .title3) private var circle = 40.0

    var body: some View {
        VStack(spacing: 0) {
            ForEach(points, id: \.self) { point in
                if point != points.first { Hairline().padding(.leading, circle + 14) }
                HStack(alignment: .top, spacing: 14) {
                    Text("\(point.number)")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                        .frame(width: circle, height: circle)
                        .background(Color(.brandRed), in: .circle)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(point.title)
                            .font(.headline)
                            .foregroundStyle(Color(.ink))
                        Text(point.detail)
                            .font(.subheadline)
                            .lineSpacing(1)
                            .foregroundStyle(Color(.inkSecondary))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 16)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Turn \(point.number), \(point.title). \(point.detail)")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 4)
        .cardBackground(radius: 30)
        .padding(.horizontal, Theme.margin)
    }
}

private struct RaceLinkCard: View {
    let weekend: RaceWeekend
    @Environment(AppModel.self) private var app

    private var status: String {
        if app.isLive(weekend), let live = app.live.snapshot(weekend.id) {
            return "Live, \(live.isLaps ? live.progress.lowercased() : live.progress)"
        }
        if weekend.raceEnd <= app.now { return "Finished" }
        return "\(RaceTime.fullDay(weekend.raceStart)), \(RaceTime.time(weekend.raceStart))"
    }

    var body: some View {
        Button {
            app.open(weekend)
        } label: {
            HStack(spacing: 12) {
                CircuitPicture(name: weekend.circuitImage, series: weekend.series, width: 80)
                VStack(alignment: .leading, spacing: 1) {
                    Text(weekend.title)
                        .font(.headline)
                        .foregroundStyle(Color(.ink))
                    Text(status)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(Color(.inkSecondary))
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Chevron()
            }
            .padding(.leading, 12)
            .padding(.trailing, 18)
            .padding(.vertical, 8)
            .frame(minHeight: 84)
            .cardBackground(radius: 28)
        }
        .buttonStyle(.pressable)
        .padding(.horizontal, Theme.margin)
    }
}

#if DEBUG
#Preview("Article, light") { PreviewApp(tab: .news, route: .article(id: "austria-brakes")) }
#Preview("Article, dark") {
    PreviewApp(tab: .news, route: .article(id: "austria-brakes")).preferredColorScheme(.dark)
}
#Preview("Largest text") {
    PreviewApp(tab: .news, route: .article(id: "austria-brakes")).dynamicTypeSize(.accessibility5)
}
#endif
