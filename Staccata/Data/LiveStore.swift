//
//  LiveStore.swift
//  Staccata
//

import Foundation
import Observation

/// The state of one live race at this moment.
nonisolated struct LiveSnapshot: Identifiable {
    let race: LiveRace
    let lap: Int
    /// 0 in a race that is counted in laps.
    let minutesLeft: Int
    /// Sorted by position.
    let cars: [LiveCar]

    var id: String { race.weekendId }
    var isLaps: Bool { race.mode == .laps }
    var totalLaps: Int { race.totalLaps ?? 0 }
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

    /// How much of the race is over, from 0 to 1.
    var done: Double {
        let total = isLaps ? Double(totalLaps) : Double((race.durationHours ?? 0) * 60)
        guard total > 0 else { return 0 }
        return min(1, max(0, (isLaps ? Double(lap) : total - Double(minutesLeft)) / total))
    }

    /// One tick per lap, or per 20 minutes in a time race.
    var tickCount: Int { isLaps ? totalLaps : (race.durationHours ?? 0) * 3 }

    var ticksDone: Int {
        guard !isLaps else { return lap }
        let elapsed = (race.durationHours ?? 0) * 60 - minutesLeft
        return Int((Double(elapsed) / 20).rounded(.up))
    }
}

nonisolated extension LiveRace {
    /// How long the cars take to spread out again after the safety car.
    private static let lapsToSpreadOut = 4
    /// Between two cars behind the safety car.
    private static let safetyCarGap = 0.55

    /// The race at a moment of the sample. The only place where gaps are worked out.
    func snapshot(at moment: SampleLoop.Moment) -> LiveSnapshot {
        let isLaps = mode == .laps
        let lap = isLaps ? (self.lap ?? 0) + moment.lapsDone : 0
        // In a timed race a lap takes longer than in the one that sets the pace.
        let lapsPassed = isLaps ? Double(moment.lapsDone) : moment.elapsed / lapSeconds
        let minutes = Double(minutesLeft ?? 0) - moment.elapsed / 60
        return LiveSnapshot(
            race: self, lap: lap, minutesLeft: isLaps ? 0 : max(0, Int(minutes.rounded(.up))),
            cars: isLaps ? bunched(order(after: lapsPassed), lap: lap) : order(after: lapsPassed)
        )
    }

    /// The cars with their gaps, sorted by position.
    private func order(after laps: Double) -> [LiveCar] {
        cars
            .map { car in
                var car = car
                // Without the tiny errors of decimals, so 3.85 shows as 3.9.
                car.gap = max(0, ((car.gap + car.gapChangePerLap * laps) * 1000).rounded() / 1000)
                return car
            }
            .enumerated()
            .sorted { ($0.element.gap, $0.offset) < ($1.element.gap, $1.offset) }
            .map(\.element)
    }

    /// Behind the safety car everyone drives right behind the next one. After it the normal gaps come back
    /// in equal steps.
    private func bunched(_ cars: [LiveCar], lap: Int) -> [LiveCar] {
        guard let span = safetyCar?.laps, lap >= span.lowerBound else { return cars }
        let share = min(1, Double(max(0, lap - span.upperBound)) / Double(Self.lapsToSpreadOut))
        guard share < 1 else { return cars }
        return cars.enumerated().map { index, car in
            var car = car
            let close = Self.safetyCarGap * Double(index)
            car.gap = close + (car.gap - close) * share
            return car
        }
    }
}

/// The one source of live timing, so every screen shows the same lap, leader and time.
@Observable
final class LiveStore {
    private let clock: any DateProviding
    private var races: [LiveRace] = []
    /// Where the sample is now. It does not count by itself, so it is right again as soon as it is asked for.
    private(set) var moment: SampleLoop.Moment
    /// When the cars started moving. Only used for their position on the map.
    let carStart = Date.now

    init(clock: any DateProviding) {
        self.clock = clock
        moment = clock.moment(at: .now)
    }

    func begin(_ races: [LiveRace]) { self.races = races }

    func snapshot(_ weekendID: String) -> LiveSnapshot? {
        races.first { $0.weekendId == weekendID }?.snapshot(at: moment)
    }

    /// When `moment` changes next. `nil` when it never does.
    var nextChange: Date? { clock.nextChange(after: .now) }

    func refresh() {
        let current = clock.moment(at: .now)
        if current != moment { moment = current }
    }

    /// Follows the clock until the task is cancelled, and wakes up only when something changes.
    func run() async {
        while !Task.isCancelled {
            refresh()
            guard let next = nextChange else { return }
            // A little late, so the change has happened for sure.
            do { try await Task.sleep(for: .seconds(max(0, next.timeIntervalSinceNow) + 0.02)) } catch { return }
        }
    }
}
