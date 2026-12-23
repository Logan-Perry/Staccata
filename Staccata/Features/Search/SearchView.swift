//
//  SearchView.swift
//  Staccata
//

import SwiftUI

/// The Search tab. Results appear from the first letter.
struct SearchView: View {
    @State private var text = ""
    @FocusState private var isFocused: Bool
    @Environment(AppModel.self) private var app

    private var query: String { text.trimmingCharacters(in: .whitespaces) }

    private var results: [SearchItem] { app.searchResults(for: query) }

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
        .pageHeader("Search") { EmptyView() } pinned: {
            SearchField(text: $text, prompt: app.library.search?.placeholder ?? "", isFocused: $isFocused)
        }
        .onChange(of: app.shell.searchFocuses) { isFocused = true }
    }

    private func resultList(_ content: SearchFile) -> some View {
        LazyVStack(spacing: 0) {
            ForEach(results) { item in
                Button {
                    app.recentSearches.add(query, sample: content.recentSample)
                    app.open(item.opens, image: item.image, from: "search-\(item.id)")
                } label: {
                    HStack(spacing: 12) {
                        TrackPicture(name: item.image, key: "search-\(item.id)")
                            .frame(width: 66)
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
    /// The items picked for search, followed by every other race weekend that matches. Races still to come
    /// are listed before finished ones.
    func searchResults(for query: String) -> [SearchItem] {
        let picked = (library.search?.items ?? []).filter { item in
            guard isShown(item.opens) else { return false }
            if case .weekend(let id) = item.opens, let weekend = library.weekend(id), weekend.matches(query) { return true }
            return item.title.localizedStandardContains(query) || item.subtitle.localizedStandardContains(query)
        }
        let listed = Set(picked.map(\.opens))
        let found = weekends.filter { $0.matches(query) && !listed.contains(.weekend(id: $0.id)) }
        let ordered = found.filter { $0.raceEnd > now } + found.filter { $0.raceEnd <= now }
        return picked + ordered.map { weekend in
            let day = isLive(weekend) ? "Live now" : RaceTime.fullDay(weekend.raceStart)
            return SearchItem(
                title: weekend.title,
                subtitle: "\(day), \(weekend.series.label)",
                image: weekend.circuitImage ?? "",
                opens: .weekend(id: weekend.id)
            )
        }
    }

    /// Search leaves out races and standings of series that are turned off.
    func isShown(_ destination: SearchDestination) -> Bool {
        switch destination {
        case .weekend(let id): library.weekend(id).map { settings.follows($0.series) } ?? true
        case .standings(let series): settings.follows(series)
        case .schedule: true
        }
    }
}

private extension RaceWeekend {
    /// By the name of the race, the track, the place or the series.
    func matches(_ query: String) -> Bool {
        [title, shortTitle, venueShort, place, series.label].contains { $0?.localizedStandardContains(query) == true }
    }
}

// MARK: - Search field

/// Looks and works like the system's field, which needs the navigation bar that the page header replaces.
private struct SearchField: View {
    @Binding var text: String
    let prompt: String
    @FocusState.Binding var isFocused: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Color(.inkSecondary))
                .accessibilityHidden(true)
            TextField("Search", text: $text, prompt: Text(prompt).foregroundStyle(Color(.inkSecondary)))
                .foregroundStyle(Color(.ink))
                .focused($isFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .accessibilityAddTraits(.isSearchField)
            if !text.isEmpty {
                Button {
                    text = ""
                    isFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color(.inkSecondary))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.trailing, -14)
                .accessibilityLabel("Clear text")
            }
        }
        .font(.body)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, 14)
        .frame(minHeight: 44)
        .contentShape(Capsule())
        // The whole field can be tapped, not just the line of text.
        .onTapGesture { isFocused = true }
        .glassEffect(.regular.interactive(), in: .capsule)
        .padding(.horizontal, Theme.margin)
        .padding(.top, 2)
        .padding(.bottom, 8)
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
            app.open(tile.opens, image: tile.image, from: "tile-\(tile.id)")
        } label: {
            Text(tile.label)
                .font(.headline)
                .foregroundStyle(tile.series.onColor)
                .padding(.horizontal, 16)
                .padding(.top, 13)
                .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
                .background(alignment: .bottomTrailing) {
                    CircuitPicture(name: tile.image, series: tile.series, width: tile.wide ? 148 : 128, trackKey: "tile-\(tile.id)")
                        .offset(x: tile.wide ? -10 : 6, y: tile.wide ? 0 : 7)
                }
                .seriesCard(tile.series, radius: 28)
        }
        .buttonStyle(.pressable)
    }

    private func circuit(_ circuit: CircuitCard) -> some View {
        Button {
            app.open(circuit.opens, image: circuit.image, from: "circuit-\(circuit.id)")
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                TrackPicture(name: circuit.image, key: "circuit-\(circuit.id)")
                    .frame(width: 124)
                    .frame(width: 132, height: 112)
                    .cardBackground(radius: 26)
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
