//
//  ArticleView.swift
//  Staccata
//

import SwiftUI

/// One of Staccata's own stories: a title, the track it is about, and the text.
struct ArticleView: View {
    let article: Article
    @State private var scroll = TodayScroll()
    @State private var position = ScrollPosition(edge: .top)
    /// Measured, because the title wraps and grows with the text size.
    @State private var headerHeight: CGFloat = 105
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    /// From the byline down to the middle of the drawn track, and to the text.
    private static let trackMiddle: CGFloat = 134
    private static let trackSpace: CGFloat = 279

    private var isSaved: Bool { app.reminders.savedStories.contains(article.id) }
    /// Where the drawn track is in its picture.
    private var picture: HeroPicture {
        HeroPicture(path: app.library.path(forImage: article.circuitImage), picture: MarkedTrack.size)
    }

    var body: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, 500)
            page
                .overlay(alignment: .top) {
                    if !typeSize.isAccessibilitySize { docked(safeTop: proxy.safeAreaInsets.top, width: width) }
                }
        }
        .background(Color(.appBackground).ignoresSafeArea())
        .navigationTitle(article.barTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    app.reminders.toggleStory(article.id)
                } label: {
                    Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(Color(.ink))
                }
                .accessibilityLabel(isSaved ? "Saved" : "Save this story")
                ShareLink(item: article.title) { ShareIcon() }
                    .accessibilityLabel("Share this story")
            }
        }
        .sensoryFeedback(.success, trigger: isSaved) { _, isSaved in isSaved }
    }

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                trackPlace
                Text(article.intro)
                    .font(.title3.weight(.semibold))
                    .lineSpacing(4)
                    .foregroundStyle(Color(.ink))
                    .padding(.horizontal, Theme.textMargin)
                ForEach(Array(article.body.enumerated()), id: \.offset) { _, block in
                    ArticleBlockView(block: block)
                }
            }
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
        VStack(alignment: .leading, spacing: 5) {
            Text(article.title)
                .font(.largeTitle.bold())
                .foregroundStyle(Color(.ink))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(article.byline)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Theme.textMargin)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
    }

    /// The space that the track rests in. With large text it is part of the page, and otherwise drawn on top.
    private var trackPlace: some View {
        Color.clear
            .frame(height: Self.trackSpace)
            .overlay {
                if typeSize.isAccessibilitySize {
                    GeometryReader { proxy in
                        track.position(x: proxy.size.width / 2, y: Self.trackMiddle)
                    }
                }
            }
            .accessibilityElement()
            .accessibilityLabel(app.spokenTrack(of: article))
            .accessibilityAddTraits(.isImage)
    }

    /// As large as the drawn track, with the shadow running over the edges.
    private var track: some View {
        Color.clear
            .frame(width: picture.box.width, height: picture.box.height)
            .overlay(alignment: .topLeading) {
                MarkedTrack(image: article.circuitImage, marks: article.marks, width: MarkedTrack.size.width)
                    .offset(x: -picture.box.minX, y: -picture.box.minY)
            }
            .accessibilityHidden(true)
    }

    private func docked(safeTop: CGFloat, width: CGFloat) -> some View {
        let dock = HeroDock.pushedPage(
            safeTop: safeTop, width: width, size: picture.box.size,
            pictureSpaceTop: headerHeight, middle: Self.trackMiddle, textTop: Self.trackSpace + 1
        )
        return DockedHero(
            // Ends 8 before the Save button.
            dock: dock, scroll: scroll, width: width, trailing: 124,
            id: article.id, title: article.barTitle, detail: article.barDetail
        ) {
            withAnimation(.smooth(duration: 0.45)) { position.scrollTo(edge: .top) }
        } picture: {
            track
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
                .padding(.top, 34)
                // A paragraph brings its own space above.
                .padding(.bottom, -14)
        case .card(let points):
            PointRows(points: points).padding(.top, 14)
        case .raceLink(let id):
            if let weekend = app.library.weekend(id) {
                RaceLinkRow(weekend: weekend).padding(.top, 34)
            }
        }
    }
}

/// The corners in the text, with the same balls as on the track.
private struct PointRows: View {
    let points: [NumberedPoint]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(points, id: \.self) { point in
                if point != points.first { Hairline() }
                HStack(alignment: .top, spacing: 12) {
                    PositionBall(position: point.number)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(point.title)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(Color(.ink))
                        Text(point.detail)
                            .font(.subheadline)
                            .foregroundStyle(Color(.inkSecondary))
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, 13)
                .padding(.bottom, 14)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Turn \(point.number), \(point.title). \(point.detail)")
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }
}

private struct RaceLinkRow: View {
    let weekend: RaceWeekend
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    private var status: String {
        if app.isLive(weekend), let live = app.live.snapshot(weekend.id) {
            return "Live, \(live.isLaps ? live.progress.lowercased() : live.progress)"
        }
        if weekend.raceEnd <= app.now { return "Finished" }
        return "\(RaceTime.fullDay(weekend.raceStart)), \(RaceTime.time(weekend.raceStart))"
    }

    var body: some View {
        Button {
            app.open(weekend, from: weekend.trackKey(in: "article"))
        } label: {
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 10))
            layout {
                CircuitPicture(name: weekend.circuitImage, series: weekend.series, width: 96, trackKey: weekend.trackKey(in: "article"))
                    // The picture has empty space at its edge.
                    .padding(.leading, -8)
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
                if !typeSize.isAccessibilitySize {
                    Spacer(minLength: 8)
                    Chevron()
                }
            }
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
            .overlay(alignment: .top) { Hairline() }
            .overlay(alignment: .bottom) { Hairline() }
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .padding(.horizontal, Theme.textMargin)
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
