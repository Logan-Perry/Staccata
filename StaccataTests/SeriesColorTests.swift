//
//  SeriesColorTests.swift
//  StaccataTests
//

import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Staccata

@MainActor
struct SeriesColorTests {
    private func color(_ hex: String) throws -> SeriesColor { try #require(SeriesColor(hex: hex)) }

    /// One pixel in, one pixel out.
    private func recolored(_ hex: String, from old: String, to new: String) throws -> [Int] {
        let pixel = try color(hex)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB)), info = CGImageAlphaInfo.premultipliedLast.rawValue
        func context(_ data: UnsafeMutableRawPointer?) -> CGContext? {
            CGContext(data: data, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space, bitmapInfo: info)
        }
        var source = [pixel.red, pixel.green, pixel.blue, 1].map { UInt8(($0 * 255).rounded()) }
        let image = try #require(source.withUnsafeMutableBytes { context($0.baseAddress)?.makeImage() })
        let result = try #require(SeriesPictures.shared.recolor(image, from: try color(old), to: try color(new)))
        var output = [UInt8](repeating: 0, count: 4)
        output.withUnsafeMutableBytes { context($0.baseAddress)?.draw(result, in: CGRect(x: 0, y: 0, width: 1, height: 1)) }
        return output.prefix(3).map(Int.init)
    }

    @Test(arguments: [("#E5382A", "#2F82DC"), ("#722015", "#19426E"), ("#808080", "#808080"), ("#FFFFFF", "#FFFFFF")])
    func redBecomesBlue(old: String, new: String) throws {
        let result = try recolored(old, from: "#E5382A", to: "#2F82DC"), expected = try color(new)
        for (a, b) in zip(result, [expected.red, expected.green, expected.blue]) { #expect(abs(a - Int((b * 255).rounded())) <= 1) }
    }

    @Test func takenColorsSwap() throws {
        var palette = SeriesPalette()
        palette.set(SeriesSwatch.blue.color, for: .f1)
        #expect(palette.name(of: .f1) == "blue")
        #expect(palette.name(of: .wec) == "red")
        palette.set(SeriesSwatch.pink.color, for: .f1)
        #expect(palette.name(of: .f1) == "pink")
        #expect(palette.name(of: .wec) == "red")
        // Back to the defaults, which are not kept.
        palette.set(SeriesSwatch.blue.color, for: .wec)
        palette.set(SeriesSwatch.red.color, for: .f1)
        #expect(palette.changed.isEmpty)
        // Two series may share a color of their own.
        palette.set(try color("#123456"), for: .f1)
        palette.set(try color("#123456"), for: .wec)
        #expect(palette.color(of: .f1) == palette.color(of: .wec))
        #expect(palette.name(of: .f1) == "custom")
    }

    @Test func survivesARestart() throws {
        let name = "test.colors.\(UUID().uuidString)", defaults = try #require(UserDefaults(suiteName: name))
        AppSettings(defaults: defaults).palette.set(SeriesSwatch.orange.color, for: .gtwc)
        #expect(AppSettings(defaults: defaults).palette.changed == ["GTWC": "#F2711C"])
        AppSettings(defaults: defaults).palette = SeriesPalette()
        #expect(AppSettings(defaults: defaults).palette.changed.isEmpty)
        // Whatever is not a color counts as the default.
        defaults.set(["F1": "red", "XX": "#123456"], forKey: "settings.seriesColors")
        #expect(AppSettings(defaults: defaults).palette.changed.isEmpty)
    }

    @Test(arguments: ["#FFFFFF", "#000000", "#FFFF00", "#808080", "#E8468F", "#0000FF"])
    func alwaysReadable(hex: String) throws {
        let color = try color(hex)
        #expect(color.contrast(with: color.onTop) >= 4.5)
        for background in ["#F1F1F1", "#1C1C1E", "#000000"] {
            let background = try self.color(background)
            for ratio in [3, 4.5] { #expect(color.readable(on: background, ratio: ratio).contrast(with: background) >= ratio) }
        }
    }

    /// The names of the pictures say which color they are drawn in.
    @Test func everyPictureKnowsItsSeries() async throws {
        let app = AppModel.preview()
        await app.load()
        for weekend in app.library.weekends {
            if let image = weekend.circuitImage { #expect(Series(picture: image) == weekend.series, "\(image)") }
        }
        for (name, series) in [("number-44", Series.f1), ("number-2", .indycar), ("number-7-indycar", .indycar), ("circuit-indianapolis-purple", .indycar)] {
            #expect(Series(picture: name) == series)
        }
    }

    @Test func keepsTheSizeOfAPicture() async throws {
        let original = try #require(UIImage(named: "timeline-bar-f1"))
        let pink = SeriesSwatch.pink.color
        let picture = try #require(await SeriesPictures.shared.load("timeline-bar-f1", of: .f1, in: pink))
        #expect(picture.size == original.size)
        #expect(picture.scale == original.scale)
        #expect(SeriesPictures.shared.cached("timeline-bar-f1", in: pink) === picture)
    }
}
