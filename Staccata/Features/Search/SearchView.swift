//
//  SearchView.swift
//  Staccata
//

import SwiftUI

/// The Search tab. Results appear from the first letter.
struct SearchView: View {
    @State private var text = ""
    @Environment(AppModel.self) private var app

    private var query: String { text.trimmingCharacters(in: .whitespaces) }

    private var results: [SearchItem] {
        (app.library.search?.items ?? []).filter { item in
            app.isShown(item.opens)
                && (item.title.localizedStandardContains(query) || item.subtitle.localizedStandardContains(query))
        }
    }

    var body: some View {
        ScrollView {
            Group {
                if let content = app.library.search {
                    if query.isEmpty {
                        SearchStart(content: content) { text = $0 }
                    } else if results.isEmpty {
                        EmptyNote(text: "Nothing found. Try a race, driver or circuit.")
                    } else {
                        resultList(content)
                    }
                }
            }
            .padding(.top, PageHeader.drop)
            .padding(.bottom, 24)
            .pageBackground()
        }
        .background(Color(.appBackground))
        .scrollDismissesKeyboard(.immediately)
        .pageHeader("Search") { EmptyView() }
        .searchable(text: $text, prompt: Text(app.library.search?.placeholder ?? ""))
        // Keeps the title in place while the keyboard is up.
        .searchPresentationToolbarBehavior(.avoidHidingContent)
        .autocorrectionDisabled()
    }

    private func resultList(_ content: SearchFile) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(results) { item in
                Button {
                    app.recentSearches.add(query, sample: content.recentSample)
                    app.open(item.opens, image: item.image)
                } label: {
                    HStack(spacing: 12) {
                        Image(item.image)
                            .resizable()
                            .aspectRatio(4 / 3, contentMode: .fit)
                            .frame(width: 66)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title)
                                .font(.headline)
                                .foregroundStyle(Color(.ink))
                            Text(item.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(Color(.inkSecondary))
                        }
                        .multilineTextAlignment(.leading)
                        Spacer(minLength: 8)
                        Chevron()
                    }
                    .padding(.vertical, 6)
                    .frame(minHeight: 70)
                    .overlay(alignment: .bottom) { Hairline() }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.pressable)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, Theme.textMargin)
        .padding(.top, 8)
    }
}

extension AppModel {
    /// Search leaves out races and standings of series that are turned off.
    func isShown(_ destination: SearchDestination) -> Bool {
        switch destination {
        case .weekend(let id): library.weekend(id).map { settings.follows($0.series) } ?? true
        case .standings(let series): settings.follows(series)
        case .schedule: true
        }
    }
}

// MARK: - Before typing

private struct SearchStart: View {
    let content: SearchFile
    let onRecent: (String) -> Void
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let recent = app.recentSearches.terms(sample: content.recentSample)
        let tiles = content.seriesTiles.filter { app.settings.follows($0.series) }
        VStack(alignment: .leading, spacing: 0) {
            title("Recent").padding(.top, 11)
            VStack(spacing: 0) {
                ForEach(recent, id: \.self) { term in
                    if term != recent.first { Hairline() }
                    Button { onRecent(term) } label: { recentRow(term) }
                        .buttonStyle(.pressable)
                }
            }
            .padding(.horizontal, Theme.textMargin)

            title("Series").padding(.top, 21)
            VStack(spacing: 10) {
                let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: typeSize.isAccessibilitySize ? 1 : 2)
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(tiles.filter { !$0.wide }) { tile($0) }
                }
                ForEach(tiles.filter(\.wide)) { tile($0) }
            }
            .padding(.horizontal, Theme.margin)
            .padding(.top, 13)

            title("Circuits").padding(.top, 25)
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(content.circuits.filter { app.isShown($0.opens) }) { circuit($0) }
                }
            }
            .contentMargins(.horizontal, Theme.margin, for: .scrollContent)
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
            .padding(.top, 13)
        }
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.title3.bold())
            .foregroundStyle(Color(.ink))
            .accessibilityAddTraits(.isHeader)
            .padding(.horizontal, Theme.textMargin)
    }

    private func recentRow(_ term: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "clock")
                .foregroundStyle(Color(.inkSecondary))
                .frame(minWidth: 20)
                .accessibilityHidden(true)
            Text(term).foregroundStyle(Color(.ink))
            Spacer()
        }
        .font(.body)
        .frame(minHeight: 48)
        .contentShape(Rectangle())
    }

    private func tile(_ tile: SeriesTile) -> some View {
        Button {
            app.open(tile.opens, image: tile.image)
        } label: {
            Text(tile.label)
                .font(.headline)
                .foregroundStyle(tile.series.onColor)
                .padding(.horizontal, 16)
                .padding(.top, 13)
                .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
                .background(alignment: .bottomTrailing) {
                    CircuitPicture(name: tile.image, series: tile.series, width: tile.wide ? 148 : 128)
                        .offset(x: tile.wide ? -10 : 6, y: tile.wide ? 0 : 7)
                }
                .seriesCard(tile.series, radius: 28)
        }
        .buttonStyle(.pressable)
    }

    private func circuit(_ circuit: CircuitCard) -> some View {
        Button {
            app.open(circuit.opens, image: circuit.image)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Image(circuit.image)
                    .resizable()
                    .aspectRatio(4 / 3, contentMode: .fit)
                    .frame(width: 124)
                    .frame(width: 132, height: 112)
                    .cardBackground(radius: 26)
                    .accessibilityHidden(true)
                Text(circuit.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                    .padding(.leading, 4)
            }
            .frame(width: 132, alignment: .leading)
        }
        .buttonStyle(.pressable)
    }
}

#if DEBUG
#Preview("Search, light") { PreviewApp(tab: .search) }
#Preview("Search, dark") { PreviewApp(tab: .search).preferredColorScheme(.dark) }
#Preview("Largest text") { PreviewApp(tab: .search).dynamicTypeSize(.accessibility5) }
#endif
