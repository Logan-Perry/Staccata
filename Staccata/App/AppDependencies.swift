//
//  AppDependencies.swift
//  Staccata
//

import Foundation

/// The services the app's screens depend on.
struct AppDependencies {
    let dateProvider: any DateProviding
    let raceRepository: any RaceRepository

    /// The one place that chooses the implementations the app runs with.
    /// Swap `FixedDateProvider()` for `SystemDateProvider()` to use the real date.
    static let live = AppDependencies(
        dateProvider: FixedDateProvider(),
        raceRepository: BundledJSONRaceRepository()
    )
}
