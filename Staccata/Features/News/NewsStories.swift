//
//  NewsStories.swift
//  Staccata
//

import SwiftUI

/// The stories, for one series or for all of them.
struct NewsStories: View {
    /// `nil` shows Staccata's own story, and then every headline by day.
    let filter: NewsFilter?
    @Environment(AppModel.self) private var app

    private struct Group: Identifiable {
        /// `nil` for today and yesterday, which need no title.
        let title: String?
        var headlines: [Headline]

        var id: String { title ?? "" }
    }

    private func isShown(_ headline: Headline) -> Bool { filter == nil || headline.series == filter?.series }

    private var hiddenCount: Int { app.privacy.showsHiddenNews ? 0 : app.hiddenHeadlines.filter(isShown).count }

    private var groups: [Group] {
        var groups: [Group] = []
        for headline in app.newsHeadlines.filter(isShown) {
            let title = dayTitle(of: headline)
            if let last = groups.last, last.title == title {
                groups[groups.count - 1].headlines.append(headline)
            } else {
                groups.append(Group(title: title, headlines: [headline]))
            }
        }
        return groups
    }

    /// "Friday" once it is older than yesterday, and then "Earlier in June".
    private func dayTitle(of headline: Headline) -> String? {
        guard let day = RaceTime.day(from: headline.date) else { return "Earlier" }
        return switch RaceTime.days(from: day, to: app.now) {
        case ...1: nil
        case 2...6: RaceTime.weekday(day)
        default: "Earlier in \(RaceTime.month(day))"
        }
    }

    var body: some View {
        let groups = groups
        VStack(alignment: .leading, spacing: 10) {
            if filter == nil, let guide = app.library.news?.lead { GuideCard(article: guide) }
            ForEach(groups) { group in
                if let title = group.title {
                    SectionHeading(title: title, top: 28, bottom: 2).padding(.horizontal, -Theme.margin)
                }
                ForEach(group.headlines) { HeadlineCard(headline: $0) }
            }
            if hiddenCount > 0 {
                HiddenStories(count: hiddenCount) {
                    withAnimation(.easeOut(duration: 0.25)) { app.privacy.showsHiddenNews = true }
                }
            } else if groups.isEmpty, let filter {
                EmptyNote(text: "No \(filter.label) news right now.")
            }
        }
        .padding(.horizontal, Theme.margin)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension AppModel {
    /// "The Glen", from the picture of a circuit.
    func placeName(ofCircuit image: String?) -> String? {
        image.flatMap { image in library.weekends.first { $0.circuitImage == image }?.spokenName }
    }
}

private extension Series {
    /// Short enough for a chip.
    var chipName: String {
        switch self {
        case .f1: "F1"
        case .wec: "WEC"
        case .imsa: "IMSA"
        case .indycar: "INDY"
        case .nascar: "NASCAR"
        case .gtwc: "GT"
        }
    }
}

/// The chip, the place and the day at the top of a story.
private struct StoryTop: View {
    let chip: String
    let place: String?
    let day: String

    var body: some View {
        SplitRow {
            HStack(spacing: 9) {
                Chip(text: chip)
                if let place { Text(place).font(.headline).foregroundStyle(Color(.ink)) }
            }
        } trailing: {
            Text(day).font(.subheadline).foregroundStyle(Color(.inkSecondary))
        }
    }
}

/// Staccata's own story, bigger than the others, with the corners it is about.
private struct GuideCard: View {
    let article: Article
    @State private var width: CGFloat = 330
    @Environment(AppModel.self) private var app

    var body: some View {
        Button { app.shell.push(.article(id: article.id)) } label: {
            VStack(alignment: .leading, spacing: 0) {
                StoryTop(
                    chip: "GUIDE", place: app.placeName(ofCircuit: article.circuitImage),
                    day: article.barDetail
                )
                Balanced { Text(article.title).font(.title.bold()).foregroundStyle(Color(.ink)) }
                    .padding(.top, 9)
                MarkedTrack(image: article.circuitImage, marks: article.marks, width: width)
                    // The picture has empty space around its track.
                    .padding(.horizontal, -14)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = max(0, $0 - 12) }
            .cardBackground(radius: 34)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(article.title), \(article.byline). \(app.spokenTrack(of: article))")
        .accessibilityHint("Opens the story")
    }
}

/// A story from another publisher. Opens in the browser, and says so.
private struct HeadlineCard: View {
    let headline: Headline
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let when = headline.spokenWhen(now: app.now)
        let day = when.prefix(1).uppercased() + when.dropFirst()
        Button { openURL(headline.url) } label: {
            VStack(alignment: .leading, spacing: 0) {
                StoryTop(chip: headline.series.chipName, place: app.placeName(ofCircuit: headline.circuitImage), day: day)
                Text(headline.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                    .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 250, alignment: .leading)
                    .padding(.top, 10)
                Spacer(minLength: 4)
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .bottom, spacing: 8))
                layout {
                    // In the text, so the arrow stays with the last word when the line wraps.
                    Text("\(headline.source)\u{00A0}\(Text(Image(systemName: "arrow.up.right")).font(.caption.weight(.semibold)))")
                        .font(.subheadline)
                        .foregroundStyle(Color(.inkSecondary))
                        .padding(.bottom, 18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let image = headline.circuitImage {
                        TrackPicture(name: image).frame(width: 190).padding(.trailing, -10)
                    } else {
                        SeriesHelmet(series: headline.series).frame(width: 170).padding(.trailing, -10)
                    }
                }
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .frame(maxWidth: .infinity, minHeight: 262, alignment: .topLeading)
            .cardBackground(radius: 34)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(headline.title), \(headline.series.label), \(when), opens \(headline.source)")
        .accessibilityAddTraits(.isLink)
    }
}

/// Says how many stories are left out, without giving anything away.
private struct HiddenStories: View {
    let count: Int
    let onShow: () -> Void

    var body: some View {
        SplitRow {
            VStack(alignment: .leading, spacing: 2) {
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
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                    .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(count == 1 ? "Show the hidden story" : "Show the hidden stories")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .cardBackground(radius: 34)
    }
}
