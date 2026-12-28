//
//  SeriesPalette.swift
//  Staccata
//

import Foundation

/// A color as three numbers from 0 to 1 in sRGB, so it can be saved, compared and calculated with.
nonisolated struct SeriesColor: Hashable, Sendable {
    let red: Double
    let green: Double
    let blue: Double

    static let white = SeriesColor(red: 1, green: 1, blue: 1), black = SeriesColor(red: 0, green: 0, blue: 0)

    init(red: Double, green: Double, blue: Double) {
        self.red = min(1, max(0, red))
        self.green = min(1, max(0, green))
        self.blue = min(1, max(0, blue))
    }

    /// "#E5382A"
    init?(hex: String) {
        let digits = hex.hasPrefix("#") ? hex.dropFirst() : Substring(hex)
        guard digits.count == 6, let value = Int(digits, radix: 16) else { return nil }
        self.init(red: Double(value >> 16) / 255, green: Double(value >> 8 & 255) / 255, blue: Double(value & 255) / 255)
    }

    var hex: String {
        let parts = [red, green, blue].map { Int(($0 * 255).rounded()) }
        return String(format: "#%02X%02X%02X", parts[0], parts[1], parts[2])
    }

    // MARK: Readable

    private var luminance: Double {
        func linear(_ value: Double) -> Double { value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// From 1 to 21, as in the accessibility guidelines.
    func contrast(with other: SeriesColor) -> Double {
        let (a, b) = (luminance, other.luminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// Black or white, whichever reads better on top of this color.
    var onTop: SeriesColor { contrast(with: .white) >= contrast(with: .black) ? .white : .black }

    /// The same color, made darker on a light background or lighter on a dark one until it stands out enough.
    func readable(on background: SeriesColor, ratio: Double) -> SeriesColor {
        let end = background.onTop
        for step in 0...50 {
            let share = Double(step) / 50
            let mixed = SeriesColor(
                red: red + (end.red - red) * share, green: green + (end.green - green) * share, blue: blue + (end.blue - blue) * share
            )
            if mixed.contrast(with: background) >= ratio { return mixed }
        }
        return end
    }
}

/// The eight colors to choose from. No two series can have the same one.
nonisolated enum SeriesSwatch: String, CaseIterable, Identifiable, Sendable {
    case red, orange, gold, green, blue, purple, pink, sky

    var id: String { rawValue }

    var color: SeriesColor {
        switch self {
        case .red: SeriesColor(red: 229 / 255, green: 56 / 255, blue: 42 / 255)
        case .orange: SeriesColor(red: 242 / 255, green: 113 / 255, blue: 28 / 255)
        case .gold: SeriesColor(red: 234 / 255, green: 176 / 255, blue: 35 / 255)
        case .green: SeriesColor(red: 23 / 255, green: 161 / 255, blue: 138 / 255)
        case .blue: SeriesColor(red: 47 / 255, green: 130 / 255, blue: 220 / 255)
        case .purple: SeriesColor(red: 134 / 255, green: 76 / 255, blue: 212 / 255)
        case .pink: SeriesColor(red: 232 / 255, green: 70 / 255, blue: 143 / 255)
        case .sky: SeriesColor(red: 66 / 255, green: 173 / 255, blue: 224 / 255)
        }
    }

    init?(_ color: SeriesColor) {
        guard let swatch = Self.allCases.first(where: { $0.color.hex == color.hex }) else { return nil }
        self = swatch
    }
}

nonisolated extension Series {
    var defaultSwatch: SeriesSwatch {
        switch self {
        case .f1: .red
        case .wec: .blue
        case .imsa: .green
        case .indycar: .purple
        case .nascar: .sky
        case .gtwc: .gold
        }
    }
}

/// The person's own color for every series. Only the ones that were changed are kept.
nonisolated struct SeriesPalette: Codable, Hashable, Sendable {
    /// Hex by series ID.
    private(set) var changed: [String: String] = [:]

    init(changed: [String: String] = [:]) {
        self.changed = changed.filter { id, hex in
            guard let series = Series(rawValue: id), let color = SeriesColor(hex: hex) else { return false }
            return color.hex != series.defaultSwatch.color.hex
        }
    }

    /// Changes with every color.
    var summary: [String] { changed.map { "\($0.key) \($0.value)" }.sorted() }

    /// `nil` when it is still the default.
    func custom(_ series: Series) -> SeriesColor? { changed[series.rawValue].flatMap(SeriesColor.init(hex:)) }

    func color(of series: Series) -> SeriesColor { custom(series) ?? series.defaultSwatch.color }

    /// "red", or "custom" for one that is not among the eight.
    func name(of series: Series) -> String { SeriesSwatch(color(of: series))?.rawValue ?? "custom" }

    /// When another series has this one of the eight, the two swap.
    mutating func set(_ color: SeriesColor, for series: Series) {
        let old = self.color(of: series)
        guard old.hex != color.hex else { return }
        if SeriesSwatch(color) != nil, let other = Series.allCases.first(where: { $0 != series && self.color(of: $0).hex == color.hex }) {
            store(old, for: other)
        }
        store(color, for: series)
    }

    private mutating func store(_ color: SeriesColor, for series: Series) {
        changed[series.rawValue] = color.hex == series.defaultSwatch.color.hex ? nil : color.hex
    }
}
