//
//  LiveStore.swift
//  Staccata
//

import Foundation
import Observation

/// The state of one live race at this moment.
struct LiveSnapshot: Identifiable {
    let race: LiveRace
    let lap: Int
    /// Sorted by position.
    let cars: [LiveCar]

    var id: String { race.weekendId }
    var isLaps: Bool { race.mode == .laps }
    var totalLaps: Int { race.totalLaps ?? 0 }
    var minutesLeft: Int { race.minutesLeft ?? 0 }
    var leader: LiveCar? { cars.first }

    /// "Lap 32 of 71" or "49 min left".
    var progress: String { isLaps ? "Lap \(lap) of \(totalLaps)" : "\(minutesLeft) min left" }

    /// "Lap 32" or "49 min left".
    var shortProgress: String { isLaps ? "Lap \(lap)" : "\(minutesLeft) min left" }

    /// The two halves of "Lap 32 of 71" or "49 min to go", for places that put them under each other.
    var progressValue: String { isLaps ? "Lap \(lap)" : "\(minutesLeft) min" }
    var progressRest: String { isLaps ? "of \(totalLaps)" : "to go" }

    /// "lap 32 of 71" or "49 minutes to go".
    var spokenProgress: String {
        isLaps ? "lap \(lap) of \(totalLaps)" : "\(minutesLeft) \(minutesLeft == 1 ? "minute" : "minutes") to go"
    }

    /// "39 to go", "Final lap" or "Finish 10:30 AM".
    var remaining: String {
        guard isLaps else { return race.finishLabel ?? "" }
        return lap >= totalLaps ? "Final lap" : "\(totalLaps - lap) to go"
    }

    /// One tick per lap, or per 20 minutes in a time race.
    var tickCount: Int { isLaps ? totalLaps : (race.durationHours ?? 0) * 3 }

    var ticksDone: Int {
        guard !isLaps else { return lap }
        let elapsed = (race.durationHours ?? 0) * 60 - minutesLeft
        return Int((Double(elapsed) / 20).rounded(.up))
    }
}

/// The one source of live timing, so every screen shows the same lap and leader.
@Observable
final class LiveStore {
    private var races: [LiveRace] = []
    private var laps: [String: Int] = [:]
    /// When the cars started moving. Only used for their position on the map.
    let carStart = Date.now

    static let secondsPerLap = 12

    func begin(_ races: [LiveRace]) {
        self.races = races
        laps = Dictionary(races.map { ($0.weekendId, $0.lap ?? 0) }, uniquingKeysWith: { first, _ in first })
    }

    func snapshot(_ weekendID: String) -> LiveSnapshot? {
        guard let race = races.first(where: { $0.weekendId == weekendID }) else { return nil }
        let lap = laps[weekendID] ?? 0
        let lapsSinceStart = Double(lap - (race.lap ?? lap))
        let cars = race.cars
            .map { car in
                var car = car
                car.gap = max(0, car.gap + car.gapChangePerLap * lapsSinceStart)
                return car
            }
            .enumerated()
            .sorted { ($0.element.gap, $0.offset) < ($1.element.gap, $1.offset) }
            .map(\.element)
        return LiveSnapshot(race: race, lap: lap, cars: cars)
    }

    /// Adds a lap every 12 seconds until the task is cancelled.
    func run() async {
        while !Task.isCancelled {
            do { try await Task.sleep(for: .seconds(Self.secondsPerLap)) } catch { return }
            advance()
        }
    }

    /// One more lap. After the last lap the race goes back to where the sample starts.
    func advance() {
        for race in races where race.mode == .laps {
            let start = race.lap ?? 0
            let lap = laps[race.weekendId] ?? start
            laps[race.weekendId] = lap >= (race.totalLaps ?? lap) ? start : lap + 1
        }
    }
}
