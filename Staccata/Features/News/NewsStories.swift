//
//  NewsStories.swift
//  Staccata
//

import SwiftUI

/// Everything under the helmets, for one series or for all of them.
struct NewsStories: View {
    /// `nil` shows Staccata's own story, and then every headline by day.
    let filter: NewsFilter?
    let width: CGFloat
    let onShowAll: () -> Void
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    private struct Group: Identifiable {
        let title: String
        /// Whether the title already says the day.
        let namesDay: Bool
        var headlines: [Headline]

        var id: String { title }
    }

    private func isShown(_ headline: Headline) -> Bool { filter == nil || headline.series == filter?.series }

    private var headlines: [Headline] { app.newsHeadlines.filter(isShown) }

    private var hiddenCount: Int { app.privacy.showsHiddenNews ? 0 : app.hiddenHeadlines.filter(isShown).count }

    private var groups: [Group] {
        if filter != nil {
            let rest = Array(headlines.dropFirst())
            return rest.isEmpty ? [] : [Group(title: "More", namesDay: false, headlines: rest)]
        }
        var groups: [Group] = []
        for headline in headlines {
            let (title, namesDay) = dayTitle(of: headline)
            if groups.last?.title == title {
                groups[groups.count - 1].headlines.append(headline)
            } else {
                groups.append(Group(title: title, namesDay: namesDay, headlines: [headline]))
            }
        }
        return groups
    }

    /// "Today", "Yesterday", "Friday", and then "Earlier in June".
    private func dayTitle(of headline: Headline) -> (String, Bool) {
        guard let day = RaceTime.day(from: headline.date) else { return ("Earlier", false) }
        if RaceTime.days(from: day, to: app.now) > 6 { return ("Earlier in \(RaceTime.month(day))", false) }
        let name = headline.spokenWhen(now: app.now)
        return (name.prefix(1).uppercased() + name.dropFirst(), true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let filter {
                SectionHeading(
                    title: filter.label, actionTitle: "All Series", actionWeight: .regular, top: 22, bottom: 0, action: onShowAll
                )
                // The track's picture reaches up over the button.
                .zIndex(1)
                if let first = headlines.first {
                    TopStory(
                        title: first.title, track: first.circuitImage.map { MarkedTrack(image: $0, width: width) },
                        source: SourceLine(headline: first, showsDay: true)
                    ) {
                        openURL(first.url)
                    }
                    .accessibilityLabel(first.spokenLabel(series: filter.label))
                    .accessibilityAddTraits(.isLink)
                } else if hiddenCount == 0 {
                    EmptyNews(series: filter.label)
                }
            } else if let guide = app.library.news?.lead {
                SectionHeading(title: "Staccata guide", top: 22, bottom: 0)
                TopStory(
                    title: guide.title, track: MarkedTrack(image: guide.circuitImage, marks: guide.marks, width: width),
                    source: Text(guide.byline).font(.subheadline).foregroundStyle(Color(.inkSecondary))
                ) {
                    app.shell.push(.article(id: guide.id))
                }
                .accessibilityLabel("\(guide.title), \(guide.byline). \(app.spokenTrack(of: guide))")
            }
            ForEach(groups) { group in
                SectionHeading(title: group.title, top: 30, bottom: 0)
                ForEach(group.headlines) { headline in
                    if headline != group.headlines.first { Hairline().padding(.horizontal, Theme.textMargin) }
                    HeadlineRow(headline: headline, showsDay: !group.namesDay, series: label(of: headline.series))
                }
            }
            if hiddenCount > 0 {
                HiddenStories(count: hiddenCount) {
                    withAnimation(.easeOut(duration: 0.25)) { app.privacy.showsHiddenNews = true }
                }
                .padding(.top, 28)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func label(of series: Series) -> String {
        app.library.news?.filters.first { $0.series == series }?.label ?? series.label
    }
}

private extension Headline {
    /// "Russell beats the clock for pole in Austria, Formula 1, opens ESPN"
    func spokenLabel(series: String) -> String { "\(title), \(series), opens \(source)" }
}

/// The big track, and the headline in the empty space at the bottom of its picture.
private struct TopStory<Source: View>: View {
    let title: String
    let track: MarkedTrack?
    let source: Source
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                track.padding(.top, -26)
                VStack(alignment: .leading, spacing: 4) {
                    Balanced {
                        Text(title)
                            .font(.title.bold())
                            .foregroundStyle(Color(.ink))
                    }
                    source.fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.leading)
                .padding(.horizontal, Theme.textMargin)
                .padding(.top, track == nil ? 14 : -14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
    }
}

/// The helmet of the series, "RACER, yesterday", and an arrow that says it opens outside the app.
private struct SourceLine: View {
    let headline: Headline
    let showsDay: Bool
    @ScaledMetric(relativeTo: .subheadline) private var helmet = 22.0
    @Environment(AppModel.self) private var app

    var body: some View {
        let source = showsDay ? "\(headline.source), \(headline.spokenWhen(now: app.now))" : headline.source
        let arrow = Text(Image(systemName: "arrow.up.right")).font(.caption2.weight(.semibold))
        HStack(alignment: .center, spacing: 5) {
            Image(headline.series.smallHelmet)
                .resizable()
                .frame(width: helmet, height: helmet * ShelfDock.pictureRatio)
                .accessibilityHidden(true)
            // In the text, so the arrow stays with the last word when the line wraps.
            Text("\(source)\u{00A0}\(arrow)")
                .font(.subheadline)
        }
        .foregroundStyle(Color(.inkSecondary))
    }
}

/// A story from another publisher. Opens in the browser.
private struct HeadlineRow: View {
    let headline: Headline
    let showsDay: Bool
    let series: String
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button {
            openURL(headline.url)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                Balanced {
                    Text(headline.title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color(.ink))
                }
                .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 330, alignment: .leading)
                SourceLine(headline: headline, showsDay: showsDay)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            .padding(.top, 14)
            .padding(.bottom, 15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.textMargin)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(headline.spokenLabel(series: series))
        .accessibilityAddTraits(.isLink)
    }
}

/// Says how many stories are left out, without giving anything away.
private struct HiddenStories: View {
    let count: Int
    let onShow: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Hairline()
            SplitRow {
                VStack(alignment: .leading, spacing: 1) {
                    Text(count == 1 ? "1 story is hidden" : "\(count) stories are hidden")
                        .font(.headline)
                        .foregroundStyle(Color(.ink))
                    Text(count == 1 ? "It gives away a result you have not seen." : "They give away results you have not seen.")
                        .font(.subheadline)
                        .foregroundStyle(Color(.inkSecondary))
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
            } trailing: {
                Button(action: onShow) {
                    Text("Show")
                        .font(.body)
                        .foregroundStyle(Color(.brandAccent))
                        .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(count == 1 ? "Show the hidden story" : "Show the hidden stories")
            }
            .padding(.vertical, 16)
        }
        .padding(.horizontal, Theme.textMargin)
    }
}
