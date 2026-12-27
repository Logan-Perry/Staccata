//
//  NewsTests.swift
//  StaccataTests
//

import Foundation
import Testing
import UIKit
@testable import Staccata

struct NewsTests {
    private static func load<File: Decodable>(_ name: String, as type: File.Type) throws -> File {
        let url = try #require(Bundle.main.url(forResource: name, withExtension: "json"))
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }

    @Test func fileLoads() throws {
        let news = try Self.load("news", as: NewsFile.self)
        #expect(Set(news.filters.map(\.series)) == Set(Series.allCases))
        #expect(!news.headlines.isEmpty)
        #expect(!news.lead.marks.isEmpty)
    }

    @Test func everyPictureExists() throws {
        let news = try Self.load("news", as: NewsFile.self)
        for name in [news.lead.circuitImage] + news.headlines.compactMap(\.circuitImage) {
            #expect(UIImage(named: name) != nil, "\(name)")
        }
        for series in Series.allCases {
            #expect(UIImage(named: "helmet-small-\(series.rawValue.lowercased())") != nil, "\(series)")
        }
    }

    @Test func everyGiveawayIsAResult() throws {
        let news = try Self.load("news", as: NewsFile.self)
        let results = try Self.load("results", as: ResultsFile.self).results
        for headline in news.headlines {
            guard let id = headline.givesAway else { continue }
            #expect(results.contains { $0.id == id && $0.series == headline.series }, "\(headline.title)")
        }
    }

    @Test func newestComesFirst() throws {
        let dates = try Self.load("news", as: NewsFile.self).headlines.map(\.date)
        #expect(dates.allSatisfy { RaceTime.day(from: $0) != nil })
        #expect(dates == dates.sorted(by: >))
    }

    /// The numbers in the story are the ones on its track.
    @Test func marksMatchTheText() throws {
        let story = try Self.load("news", as: NewsFile.self).lead
        let numbers = story.body.flatMap { block -> [Int] in
            if case .card(let points) = block { points.map(\.number) } else { [] }
        }
        #expect(story.marks.map(\.number) == numbers)
    }

    /// On the upright picture the corners are on the track, in the same order of the lap.
    @MainActor @Test func marksMoveToTheUprightPicture() async throws {
        let app = AppModel.preview()
        await app.load()
        let story = try #require(app.library.news?.lead)
        let flat = app.library.path(forImage: story.circuitImage), upright = app.library.heroPath(forImage: story.circuitImage)
        #expect(flat.count == upright.count)
        let marks = app.library.heroMarks(story.marks, circuit: story.circuitImage)
        #expect(marks.map(\.number) == story.marks.map(\.number))
        let places = marks.compactMap { mark in upright.firstIndex { $0.x == mark.x && $0.y == mark.y } }
        #expect(places.count == marks.count)
    }
}
