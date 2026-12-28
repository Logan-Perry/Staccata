//
//  AppDependencies.swift
//  Staccata
//

import Foundation

/// The services the app's screens depend on.
nonisolated struct AppDependencies: Sendable {
    var dateProvider: any DateProviding
    var raceRepository: any RaceRepository
    var weekendRepository: any WeekendRepository
    var liveRaceRepository: any LiveRaceRepository
    var resultsRepository: any ResultsRepository
    var newsRepository: any NewsRepository
    var searchRepository: any SearchRepository

    /// The one place that chooses the implementations the app runs with.
    /// Swap `SampleDateProvider()` for `SystemDateProvider()` to use the real date.
    static let live = AppDependencies(
        dateProvider: SampleDateProvider(),
        raceRepository: BundledJSONRaceRepository(),
        weekendRepository: BundledJSONWeekendRepository(),
        liveRaceRepository: BundledJSONLiveRaceRepository(),
        resultsRepository: BundledJSONResultsRepository(),
        newsRepository: BundledJSONNewsRepository(),
        searchRepository: BundledJSONSearchRepository()
    )
}
