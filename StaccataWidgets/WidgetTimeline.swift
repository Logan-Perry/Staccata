//
//  WidgetTimeline.swift
//  StaccataWidgets
//

import AppIntents
import WidgetKit

/// One moment of a widget. The state is only missing in the gallery, before anything is loaded.
nonisolated struct RaceEntry: TimelineEntry {
    let date: Date
    var state: WidgetState?
    var standings: Standings?
    var palette = SeriesPalette()
}

nonisolated enum WidgetTimeline {
    /// Now and every change in the next hour.
    static func entries(standings series: String? = nil, from date: Date = .now) async -> [RaceEntry] {
        guard let season = try? await Season.load(
            races: BundledJSONRaceRepository(), details: BundledJSONWeekendRepository(), results: BundledJSONResultsRepository()
        ), let races = try? await BundledJSONLiveRaceRepository().liveRaces() else { return [RaceEntry(date: date)] }
        let hidden = Set(season.results.map(\.id))
        // The same settings the app uses.
        let (followed, order, helmet, palette, hides) = await MainActor.run {
            let settings = AppSettings(defaults: AppGroup.defaults), privacy = ResultsPrivacy(defaults: AppGroup.defaults)
            return (settings.followed, settings.seriesOrder, settings.helmet, settings.palette, hidden.filter(privacy.hides))
        }
        let standings = season.standings.first { $0.series.rawValue == series }
            ?? order.lazy.filter(followed.contains).compactMap { series in season.standings.first { $0.series == series } }.first
            ?? season.standings.first
        let loop = SampleLoop.shared
        return loop.widgetDates(from: date).map { moment in
            let state = WidgetState(
                season: season, races: races, moment: loop.moment(at: moment), followed: followed, order: order,
                helmet: helmet, hides: hides.contains
            )
            return RaceEntry(date: moment, state: state, standings: standings, palette: palette)
        }
    }
}

nonisolated struct RaceProvider: TimelineProvider {
    func placeholder(in context: Context) -> RaceEntry { RaceEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (RaceEntry) -> Void) {
        Task { completion(await WidgetTimeline.entries().first ?? RaceEntry(date: .now)) }
    }

    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<RaceEntry>) -> Void) {
        Task { completion(Timeline(entries: await WidgetTimeline.entries(), policy: .atEnd)) }
    }
}

// MARK: - Standings

/// A series to pick, only the ones we have standings for.
nonisolated struct StandingsSeries: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Series"
    static let defaultQuery = StandingsSeriesQuery()

    /// The ID in the data, such as "F1".
    let id: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(SeriesDisplayNames.shortName(for: id))")
    }
}

nonisolated struct StandingsSeriesQuery: EntityQuery {
    private func all() async throws -> [StandingsSeries] {
        try await BundledJSONResultsRepository().standings().map { StandingsSeries(id: $0.series.rawValue) }
    }

    func entities(for ids: [String]) async throws -> [StandingsSeries] { try await all().filter { ids.contains($0.id) } }

    func suggestedEntities() async throws -> [StandingsSeries] { try await all() }

    /// The first one the person follows.
    func defaultResult() async -> StandingsSeries? {
        guard let all = try? await all() else { return nil }
        let followed = await MainActor.run {
            let settings = AppSettings(defaults: AppGroup.defaults)
            return settings.seriesOrder.filter(settings.follows).map(\.rawValue)
        }
        return followed.lazy.compactMap { id in all.first { $0.id == id } }.first ?? all.first
    }
}

struct PickSeriesIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Standings"
    static let description = IntentDescription("Picks the series.")

    @Parameter(title: "Series") var series: StandingsSeries?
}

nonisolated struct StandingsProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> RaceEntry { RaceEntry(date: .now) }

    func snapshot(for configuration: PickSeriesIntent, in context: Context) async -> RaceEntry {
        await WidgetTimeline.entries(standings: configuration.series?.id).first ?? RaceEntry(date: .now)
    }

    func timeline(for configuration: PickSeriesIntent, in context: Context) async -> Timeline<RaceEntry> {
        Timeline(entries: await WidgetTimeline.entries(standings: configuration.series?.id), policy: .atEnd)
    }
}

// MARK: - Show

/// "Show" in the Last result widget. Saved where the app looks too, and it never opens the app.
struct ShowResultIntent: AppIntent {
    static let title: LocalizedStringResource = "Show the Result"
    static let isDiscoverable = false

    @Parameter(title: "Result") var resultID: String

    init() {}

    init(resultID: String) { self.resultID = resultID }

    func perform() async throws -> some IntentResult {
        await MainActor.run { ResultsPrivacy(defaults: AppGroup.defaults).reveal(resultID) }
        return .result()
    }
}
