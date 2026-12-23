//
//  NewsView.swift
//  Staccata
//

import SwiftUI

/// The News tab: Staccata's own story, and headlines from elsewhere.
struct NewsView: View {
    /// `nil` shows everything.
    @State private var series: Series?
    @Environment(AppModel.self) private var app

    /// The chosen filter, unless that series is no longer followed.
    private var filter: Series? { series.flatMap { app.settings.follows($0) ? $0 : nil } }

    private var headlines: [Headline] {
        app.headlines.filter { filter == nil || $0.series == filter }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                filters
                if filter == nil, let story = app.library.news?.lead {
                    Button {
                        app.shell.push(.article(id: story.id))
                    } label: {
                        LeadStory(article: story)
                    }
                    .buttonStyle(.pressable)
                    .padding(.horizontal, Theme.margin)
                    .padding(.top, 13)
                }
                SectionHeading(title: "Latest", top: filter == nil ? 27 : 28)
                if headlines.isEmpty {
                    EmptyNote(text: "No headlines right now.")
                }
                VStack(spacing: 10) {
                    ForEach(headlines) { HeadlineCard(headline: $0) }
                }
                .padding(.horizontal, Theme.margin)
            }
            .padding(.bottom, 24)
            .pageBackground()
        }
        .background(Color(.appBackground))
        .navigationTitle("News")
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar { ProfileToolbarItem() }
        .sensoryFeedback(.selection, trigger: series)
    }

    private var filters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(app.library.news?.filters ?? []) { item in
                    if item.series.map(app.settings.follows) ?? true {
                        filterButton(item)
                    }
                }
            }
        }
        .contentMargins(.horizontal, Theme.margin, for: .scrollContent)
        .scrollIndicators(.hidden)
        .padding(.top, 5)
    }

    private func filterButton(_ item: NewsFilter) -> some View {
        let isChosen = item.series == filter
        return Button {
            series = item.series
        } label: {
            Text(item.label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isChosen ? Color(.appBackground) : Color(.ink))
                .padding(.horizontal, 16)
                .frame(minHeight: 38)
                .background(isChosen ? Color(.ink) : Color(.surfaceFill), in: .capsule)
                .padding(.vertical, 3)
                .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

private struct LeadStory: View {
    let article: Article

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(article.byline)
                .font(.subheadline.weight(.medium))
            Text(article.title)
                .font(.title.bold())
                .frame(maxWidth: 290, alignment: .leading)
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 20)
        .padding(.top, 190)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, minHeight: 392, alignment: .bottomLeading)
        .background(alignment: .bottom) {
            LinearGradient(colors: [.clear, .black.opacity(0.86)], startPoint: .top, endPoint: .bottom)
                .frame(height: 210)
        }
        .background { CroppedPicture(name: article.image, pictureSize: 480, offset: CGSize(width: -66, height: -62)) }
        .clipShape(RoundedRectangle.card(34))
        .lightRim(in: RoundedRectangle.card(34))
        .accessibilityElement(children: .combine)
    }
}

/// A story from another publisher. Opens in the browser.
private struct HeadlineCard: View {
    let headline: Headline
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize

    /// "Yesterday" follows a comma, so it starts with a small letter. Days and months keep theirs.
    private var when: String {
        ["Yesterday", "Today"].contains(headline.when) ? headline.when.lowercased() : headline.when
    }

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 14))
        Button {
            openURL(headline.url)
        } label: {
            layout {
                headline.series.color
                    .overlay {
                        CircuitPicture(name: headline.image, series: headline.series, width: 112)
                    }
                    .frame(width: 104, height: 84)
                    .clipShape(RoundedRectangle.card(20))
                VStack(alignment: .leading, spacing: 5) {
                    Text(headline.title)
                        .font(.headline)
                        .foregroundStyle(Color(.ink))
                    HStack(spacing: 5) {
                        Text("\(headline.source), \(when)")
                        Image(systemName: "arrow.up.right")
                            .font(.caption2.weight(.semibold))
                    }
                    .font(.footnote)
                    .foregroundStyle(Color(.inkSecondary))
                }
                .multilineTextAlignment(.leading)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardBackground(radius: 28)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("\(headline.title), opens \(headline.source)")
        .accessibilityAddTraits(.isLink)
    }
}

#if DEBUG
#Preview("News, light") { PreviewApp(tab: .news) }
#Preview("News, dark") { PreviewApp(tab: .news).preferredColorScheme(.dark) }
#Preview("Largest text") { PreviewApp(tab: .news).dynamicTypeSize(.accessibility5) }
#endif
