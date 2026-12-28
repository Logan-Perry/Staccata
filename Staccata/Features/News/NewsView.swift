//
//  NewsView.swift
//  Staccata
//

import SwiftUI

/// The News tab: Staccata's own story, and headlines from elsewhere. One card per story.
struct NewsView: View {
    /// `nil` shows everything.
    @State private var series: Series?
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The followed series. One alone needs no row to choose from.
    private var filters: [NewsFilter] {
        let all = app.library.news?.filters ?? []
        let followed = Series.allCases.filter(app.settings.follows).compactMap { series in all.first { $0.series == series } }
        return followed.count > 1 ? followed : []
    }

    /// The chosen series, unless it is no longer followed.
    private var filter: NewsFilter? { filters.first { $0.series == series } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if !filters.isEmpty { filterRow }
                NewsStories(filter: filter)
                    .id(filter?.series)
                    .transition(.opacity)
                    .padding(.top, filters.isEmpty ? 2 : 14)
            }
            .padding(.bottom, 24)
            .pageBackground()
        }
        .tabBarExpandsAtTop()
        .pageHeader("News") { ProfileButton() }
        .background(Color(.appBackground))
        .sensoryFeedback(.selection, trigger: series)
    }

    private var filterRow: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                capsule("All", target: nil, spoken: "All news")
                ForEach(filters) { capsule($0.label, target: $0.series, spoken: "\($0.label) news") }
            }
        }
        .contentMargins(.horizontal, Theme.margin, for: .scrollContent)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
    }

    private func capsule(_ title: String, target: Series?, spoken: String) -> some View {
        let isChosen = filter?.series == target
        return Button {
            withAnimation(.easeOut(duration: reduceMotion ? 0.2 : 0.28)) { series = target }
        } label: {
            Text(title)
                .font(.headline)
                .foregroundStyle(isChosen ? Color(.onMainButton) : Color(.ink))
                .padding(.horizontal, 18)
                .frame(minHeight: 44)
                .background(isChosen ? Color(.mainButton) : Color(.surfaceFill), in: .capsule)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel(spoken)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

#if DEBUG
#Preview("News, light") { PreviewApp(tab: .news) }
#Preview("News, dark") { PreviewApp(tab: .news).preferredColorScheme(.dark) }
#Preview("Results hidden") { PreviewApp(tab: .news) { $0.privacy.isHiding = true } }
#Preview("One series") { PreviewApp(tab: .news) { app in Series.allCases.dropFirst().forEach { app.settings.setFollowing($0, false) } } }
#Preview("Largest text") { PreviewApp(tab: .news).dynamicTypeSize(.accessibility5) }
#endif
