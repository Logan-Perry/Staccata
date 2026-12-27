//
//  ArticleView.swift
//  Staccata
//

import SwiftUI

/// One of Staccata's own stories: the track it is about with its corners, and the text on the panel.
struct ArticleView: View {
    let article: Article
    @Environment(AppModel.self) private var app

    private var isSaved: Bool { app.reminders.savedStories.contains(article.id) }
    private var series: Series { app.library.weekends.first { $0.circuitImage == article.circuitImage }?.series ?? .f1 }

    var body: some View {
        PanelPage(title: PanelTitle(title: article.title, subtitle: article.byline, style: .headline), half: 520) {
            HeroTrack(
                circuit: article.circuitImage, series: series, height: 270, maxWidth: 330,
                marks: app.library.heroMarks(article.marks, circuit: article.circuitImage)
            )
            .accessibilityElement()
            .accessibilityLabel(app.spokenTrack(of: article))
            .accessibilityAddTraits(.isImage)
        } buttons: {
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
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                Text(article.intro)
                    .font(.title3.weight(.semibold))
                    .lineSpacing(3)
                    .foregroundStyle(Color(.ink))
                    .padding(.horizontal, Theme.textMargin)
                    .padding(.top, 16)
                ForEach(Array(article.body.enumerated()), id: \.offset) { _, block in
                    ArticleBlockView(block: block)
                }
            }
        }
        .sensoryFeedback(.success, trigger: isSaved) { _, isSaved in isSaved }
    }
}

extension RaceLibrary {
    /// The marks belong to the lying picture of a circuit. On the upright one they go to the same point of the
    /// lap: the path of both pictures starts at the same place and has its points in the same order.
    func heroMarks(_ marks: [CornerMark], circuit: String) -> [CornerMark] {
        let flat = path(forImage: circuit), upright = heroPath(forImage: circuit)
        guard !flat.isEmpty, !upright.isEmpty else { return [] }
        return marks.compactMap { mark in
            // In the picture's own proportions, which are 4 to 3.
            let distances = flat.map { hypot(($0.x - mark.x) * 4, ($0.y - mark.y) * 3) }
            guard let nearest = distances.indices.min(by: { distances[$0] < distances[$1] }) else { return nil }
            let point = upright[nearest * upright.count / flat.count]
            return CornerMark(number: mark.number, x: point.x, y: point.y)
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
                .lineSpacing(5)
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
                .padding(.bottom, -12)
        case .card(let points):
            VStack(spacing: 0) {
                ForEach(points, id: \.self) { point in
                    ListRow(
                        name: point.title, detail: point.detail, showsLine: point != points.first,
                        spoken: "Turn \(point.number), \(point.title). \(point.detail)"
                    ) {
                        PositionBall(position: point.number)
                    }
                    .padding(.vertical, 2)
                }
            }
            .padding(.horizontal, Theme.textMargin)
            .padding(.top, 18)
        case .raceLink(let id):
            if let weekend = app.library.weekend(id) {
                let place = weekend.spokenName
                Button { app.open(weekend) } label: {
                    MainButtonLabel(title: app.isLive(weekend) ? "See \(place) Live" : "See \(place)")
                }
                .buttonStyle(.pressable)
                .padding(.horizontal, Theme.margin)
                .padding(.top, 34)
            }
        }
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
