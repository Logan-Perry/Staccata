//
//  LiveRace.swift
//  Staccata
//
//  Created by Logan Perry on 10/18/26.
//

import Foundation

/// Placeholder model used until real race data is wired up.
struct LiveRace {
    struct Standing: Identifiable {
        let position: Int
        let driver: String
        let gap: String
        var id: Int { position }
    }

    struct Circuit {
        let name: String
        let length: String
        let turns: Int
        let country: String
    }

    struct FastestLap {
        let time: String
        let driver: String
    }

    let series: String
    let eventName: String
    let circuit: Circuit
    let fastestLap: FastestLap
    let standings: [Standing]
    let currentLap: Int
    let totalLaps: Int

    static let sample = LiveRace(
        series: "Formula 1",
        eventName: "Japanese Grand Prix",
        circuit: Circuit(name: "Suzuka Circuit", length: "5.807km", turns: 18, country: "Japan"),
        fastestLap: FastestLap(time: "1:21.4", driver: "Lewis Hamilton"),
        standings: [
            Standing(position: 1, driver: "M. Verstappen", gap: "Leader"),
            Standing(position: 2, driver: "G. Russell", gap: "+4.2s"),
            Standing(position: 3, driver: "L. Hamilton", gap: "+9.4s"),
            Standing(position: 4, driver: "K. Antonelli", gap: "+12.3s"),
            Standing(position: 5, driver: "L. Norris", gap: "+15.7s")
        ],
        currentLap: 43,
        totalLaps: 53
    )
}
