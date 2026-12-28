//
//  RaceActivity.swift
//  Staccata
//

import ActivityKit
import Foundation

/// What the Live Activity knows. One activity for all races, with the first one big.
nonisolated struct RaceActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable, Sendable {
        /// Up to two.
        var races: [ActivityRace]
    }
}

nonisolated struct ActivityRace: Codable, Hashable, Identifiable, Sendable {
    enum Phase: Codable, Hashable, Sendable { case countdown(until: Date), racing, finished }

    struct Car: Codable, Hashable, Sendable {
        let name: String
        let gap: Double
    }

    /// The weekend.
    let id: String
    /// "Austria"
    let name: String
    /// "Austrian Grand Prix"
    let title: String
    let series: Series
    let circuitImage: String?
    let phase: Phase
    /// `nil` in a race against the clock.
    let lap: Int?
    let totalLaps: Int
    let minutesLeft: Int
    /// From 0 to 1.
    let done: Double
    let isSafetyCar: Bool
    let isHidden: Bool
    /// The first three. Empty when the order is hidden, so no name can ever slip through.
    let top: [Car]
}

nonisolated extension ActivityRace {
    /// "Lap 32 of 71" or "49 min to go".
    var progress: String {
        if phase == .finished { return "Finished" }
        return lap.map { "Lap \($0) of \(totalLaps)" } ?? "\(minutesLeft) min to go"
    }

    /// "Lap 32" or "49 min".
    var shortProgress: String { lap.map { "Lap \($0)" } ?? "\(minutesLeft) min" }

    /// "32" or "49".
    var number: String { "\(lap ?? minutesLeft)" }

    var spokenProgress: String {
        if phase == .finished { return "finished" }
        return lap.map { "lap \($0) of \(totalLaps)" } ?? "\(minutesLeft) \(minutesLeft == 1 ? "minute" : "minutes") to go"
    }

    /// "Austria, lap 32 of 71, safety car"
    var spoken: String { "\(name), \(spokenProgress)\(isSafetyCar ? ", safety car" : "")" }

    /// "Lionspeed leads", or `nil` when that is hidden.
    var leads: String? { top.first.map { "\($0.name.replacingOccurrences(of: " GP", with: "")) leads" } }

    /// "Russell wins", or "Austria has finished" when that is hidden.
    var finish: String { top.first.map { "\($0.name) wins" } ?? "\(name) has finished" }

    /// "Leader", "Winner" or "+2.1s".
    func value(at index: Int) -> String {
        index > 0 ? GapText.gap(top[index].gap) : phase == .finished ? "Winner" : "Leader"
    }

    func spokenCar(at index: Int) -> String {
        let car = top[index]
        let gap = index > 0 ? "\(GapText.spoken(car.gap)) behind" : phase == .finished ? "winner" : "leader"
        return "Position \(index + 1), \(car.name), \(gap)"
    }

    // MARK: Opening the race

    /// Opens the live race in the app.
    var link: URL? { URL(string: "staccata://live/\(id)") }

    /// The weekend a link leads to.
    static func id(from link: URL) -> String? {
        link.scheme == "staccata" && link.host() == "live" ? link.lastPathComponent : nil
    }
}
