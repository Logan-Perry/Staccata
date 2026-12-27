//
//  ResultsTests.swift
//  StaccataTests
//

import Foundation
import Testing
import UIKit
@testable import Staccata

/// Keeps every race page as full as the others, also for races that are added later.
struct ResultsTests {
    private static func load() throws -> [RaceResult] {
        let url = try #require(Bundle.main.url(forResource: "results", withExtension: "json"))
        return try JSONDecoder().decode(ResultsFile.self, from: Data(contentsOf: url)).results
    }

    @Test func thereAreResults() throws {
        let results = try Self.load()
        #expect(!results.isEmpty)
        #expect(Set(results.map(\.id)).count == results.count)
    }

    @Test func everyRaceIsFull() throws {
        for result in try Self.load() {
            #expect(result.reasons.count == 4, "\(result.id)")
            #expect(result.facts.count == 4, "\(result.id)")
            #expect(result.story.count >= 7, "\(result.id)")
        }
    }

    @Test func everyGridIsComplete() throws {
        for result in try Self.load() {
            #expect(result.finishers.map(\.position) == Array(1...result.finishers.count), "\(result.id)")
            let shown = result.showAllLabel.split(separator: " ").compactMap { Int($0) }.first
            #expect(result.finishers.count + result.retired.count == shown, "\(result.id)")
        }
    }

    @Test func everyPictureExists() throws {
        for result in try Self.load() {
            let picture = result.circuitImage ?? result.numberImage
            #expect(UIImage(named: picture) != nil, "\(result.id): \(picture)")
        }
        for color in HelmetColor.allCases {
            for part in ["body", "stripe", "button-body", "button-stripe"] {
                #expect(UIImage(named: "helmet-\(part)-\(color.rawValue)") != nil, "\(part) \(color)")
            }
        }
    }

    /// Nothing that is shown before the reveal may name the winner.
    @Test func titlesDoNotGiveTheWinnerAway() throws {
        for result in try Self.load() {
            for text in [result.title, result.tileTitle, result.seriesLabel, result.date] {
                #expect(!text.contains(result.barTitle), "\(result.id): \(text)")
                #expect(!text.contains(result.tileWinner), "\(result.id): \(text)")
            }
        }
    }

    @Test func winningTimesAreShort() throws {
        let times = try Dictionary(uniqueKeysWithValues: Self.load().map { ($0.id, $0.shortWinningTime) })
        #expect(times["monaco"] == "2:23:31.2")
        #expect(times["road"] == "1:51:06.4")
        #expect(times["lemans"] == "381 laps")
    }
}
