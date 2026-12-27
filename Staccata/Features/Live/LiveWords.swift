//
//  LiveWords.swift
//  Staccata
//

import Foundation

/// What is happening to a car, in plain words next to its gap.
nonisolated enum LiveWords: String {
    case inControl = "In control"
    case underPressure = "Under pressure"
    case notStopped = "Has not stopped yet"
    case closingIn = "Closing in"
    case fallingBack = "Falling back"
    case steady = "Steady"

    /// A car this close behind can attack.
    static let attack = 1.5
    /// Smaller changes per lap say nothing.
    static let change = 0.05
    /// The data has decimals such as 0.1, which computers cannot store exactly.
    private static let rounding = 1e-6

    /// The first one that fits, from top to bottom. The gaps in the data are to the leader, so the ones between
    /// two cars are worked out first.
    static func of(_ index: Int, in cars: [LiveCar], lap: Int) -> LiveWords {
        let car = cars[index]
        let behind = index + 1 < cars.count ? cars[index + 1] : nil
        let isChased = behind.map { $0.gapChangePerLap - car.gapChangePerLap < -rounding } ?? false
        if index == 0, !isChased { return .inControl }
        if let behind, isChased, behind.gap - car.gap <= attack + rounding { return .underPressure }

        let hasStopped = { (car: LiveCar) in car.stopLap.map { $0 <= lap } ?? false }
        if !hasStopped(car), cars.filter(hasStopped).count * 2 >= cars.count { return .notStopped }

        guard index > 0 else { return .steady }
        let toCarAhead = car.gapChangePerLap - cars[index - 1].gapChangePerLap
        if toCarAhead < -change - rounding { return .closingIn }
        if toCarAhead > change + rounding { return .fallingBack }
        return .steady
    }
}
