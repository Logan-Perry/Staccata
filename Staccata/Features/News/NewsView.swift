//
//  NewsView.swift
//  Staccata
//

import SwiftUI

/// The News tab: a helmet for every series, Staccata's own story, and headlines from elsewhere.
struct NewsView: View {
    /// `nil` shows everything.
    @State private var series: Series?
    @State private var scroll = TodayScroll()
    @State private var position = ScrollPosition(edge: .top)
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The space at the top that the system's soft edge covers.
    private static let barHeight: CGFloat = 44
    /// Where the row of helmets rests, below the safe area.
    private static let shelfTop: CGFloat = 64

    /// The followed series. One alone needs no row to choose from.
    private var filters: [NewsFilter] {
        let followed = (app.library.news?.filters ?? []).filter { app.settings.follows($0.series) }
        return followed.count > 1 ? followed : []
    }

    /// The chosen series, unless it is no longer followed.
    private var filter: NewsFilter? { filters.first { $0.series == series } }

    private var isLarge: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        GeometryReader { proxy in
            let width = min(proxy.size.width, 500)
            // Everything here is measured from the safe area.
            let dock = ShelfDock(safeTop: 0, width: width, restTop: Self.shelfTop, count: filters.count)
            page(width: width, height: proxy.size.height, dock: dock)
                .overlay(alignment: .topLeading) { NewsTitle(scroll: scroll) }
                .overlay(alignment: .top) {
                    if !filters.isEmpty, !isLarge {
                        ShelfHelmets(filters: filters, chosen: filter?.series, dock: dock, scroll: scroll)
                            .frame(width: width)
                    }
                }
                .overlay(alignment: .topTrailing) { NewsProfileButton(scroll: scroll) }
        }
        .background(Color(.appBackground).ignoresSafeArea())
        .navigationTitle("News")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .navigationBar)
        .sensoryFeedback(.selection, trigger: series)
    }

    private func page(width: CGFloat, height: CGFloat, dock: ShelfDock) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if isLarge, !filters.isEmpty {
                    LargeShelf(filters: filters, chosen: filter?.series, onChoose: choose)
                } else if !filters.isEmpty {
                    Color.clear
                        .frame(height: ShelfDock.restHeight)
                        .overlay(alignment: .topLeading) {
                            ShelfButtons(filters: filters, chosen: filter?.series, dock: dock, scroll: scroll, onChoose: choose)
                        }
                        // Over the stories that scroll under the small bar.
                        .zIndex(1)
                }
                ZStack(alignment: .topLeading) {
                    NewsStories(filter: filter, width: width) { choose(nil) }
                        .id(filter?.series)
                        .transition(.raceSwitch)
                }
            }
            .padding(.top, (filters.isEmpty ? Self.shelfTop - 12 : Self.shelfTop) - Self.barHeight)
            .padding(.bottom, 24)
            // Always long enough to keep the helmets in the bar when a series has only a few stories.
            .frame(minHeight: height - Self.barHeight + ShelfDock.end, alignment: .top)
            .pageBackground()
        }
        .onScrollGeometryChange(for: CGFloat.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top
        } action: { _, y in
            scroll.update(y)
        }
        .scrollPosition($position)
        // Only here for the system's soft edge. The helmets are above the page, so they stay sharp.
        .safeAreaBar(edge: .top, spacing: 0) {
            Color.clear.frame(height: Self.barHeight).allowsHitTesting(false)
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
        .scrollEdgeEffectHidden(scroll.isAtRest, for: .top)
        .tabBarExpandsAtTop()
    }

    /// Choosing the chosen series again shows everything.
    private func choose(_ newSeries: Series?) {
        // The helmets stay in the bar, and the new top story comes into view.
        if !isLarge, scroll.y > ShelfDock.end { position.scrollTo(y: ShelfDock.end) }
        withAnimation(.easeOut(duration: reduceMotion ? 0.2 : 0.28)) {
            series = newSeries == filter?.series ? nil : newSeries
        }
    }
}

struct EmptyNews: View {
    let series: String

    var body: some View { EmptyNote(text: "No \(series) news right now.") }
}

#if DEBUG
#Preview("News, light") { PreviewApp(tab: .news) }
#Preview("News, dark") { PreviewApp(tab: .news).preferredColorScheme(.dark) }
#Preview("Results hidden") { PreviewApp(tab: .news) { $0.privacy.isHiding = true } }
#Preview("One series") { PreviewApp(tab: .news) { app in Series.allCases.dropFirst().forEach { app.settings.setFollowing($0, false) } } }
#Preview("Largest text") { PreviewApp(tab: .news).dynamicTypeSize(.accessibility5) }
#endif
