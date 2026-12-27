//
//  LiveWordsTests.swift
//  StaccataTests
//

import Foundation
import Testing
@testable import Staccata

struct LiveWordsTests {
    private func car(_ gap: Double, _ change: Double, stop: Int? = nil) throws -> LiveCar {
        var json: [String: Any] = ["name": "\(gap)", "team": "", "gap": gap, "gapChangePerLap": change]
        json["stopLap"] = stop
        return try JSONDecoder().decode(LiveCar.self, from: JSONSerialization.data(withJSONObject: json))
    }

    private func races() throws -> [LiveRace] {
        let url = try #require(Bundle.main.url(forResource: "live", withExtension: "json"))
        return try JSONDecoder().decode(LiveFile.self, from: Data(contentsOf: url)).races
    }

    private func words(_ race: LiveRace) -> [LiveWords] {
        race.cars.indices.map { LiveWords.of($0, in: race.cars, lap: race.lap ?? 0) }
    }

    @Test func everyCarInAustria() throws {
        let race = try #require(try races().first { $0.mode == .laps })
        #expect(words(race) == [
            .inControl, .steady, .closingIn, .notStopped, .underPressure,
            .closingIn, .fallingBack, .steady, .notStopped, .steady
        ])
    }

    /// Nobody has a stop in the data of a timed race, so nobody is told that they still have to.
    @Test func everyCarAtSpa() throws {
        let race = try #require(try races().first { $0.mode == .time })
        #expect(words(race) == [
            .inControl, .fallingBack, .closingIn, .fallingBack, .closingIn, .fallingBack, .closingIn, .fallingBack
        ])
    }

    @Test func leaderUnderPressure() throws {
        #expect(LiveWords.of(0, in: [try car(0, 0), try car(1.5, -0.1)], lap: 10) == .underPressure)
        // Closer every lap, but still too far away to attack.
        #expect(LiveWords.of(0, in: [try car(0, 0), try car(1.6, -0.1)], lap: 10) == .steady)
    }

    /// Both cars lose the same time to the leader, so nothing changes between them.
    @Test func gapsAreBetweenTheTwoCars() throws {
        let cars = [try car(0, 0), try car(10, 0.4), try car(11, 0.4)]
        #expect(LiveWords.of(1, in: cars, lap: 10) == .fallingBack)
        #expect(LiveWords.of(2, in: cars, lap: 10) == .steady)
    }

    @Test func exactlyTheLimitIsSteady() throws {
        #expect(LiveWords.of(1, in: [try car(0, 0.1), try car(5, 0.15)], lap: 10) == .steady)
        #expect(LiveWords.of(1, in: [try car(0, 0.15), try car(5, 0.1)], lap: 10) == .steady)
    }

    @Test func stopsOnlyCountOnceHalfTheFieldHasStopped() throws {
        let cars = [try car(0, 0, stop: 20), try car(5, 0), try car(9, 0), try car(12, 0, stop: 30)]
        #expect(LiveWords.of(1, in: cars, lap: 25) == .steady)
        #expect(LiveWords.of(1, in: cars, lap: 30) == .notStopped)
    }
}
