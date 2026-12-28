//
//  Series.swift
//  Staccata
//

import Foundation

/// The six racing series the app covers. Raw values match the IDs in the data files.
nonisolated enum Series: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case f1 = "F1"
    case wec = "WEC"
    case imsa = "IMSA"
    case indycar = "INDYCAR"
    case nascar = "NASCAR"
    case gtwc = "GTWC"

    var id: String { rawValue }

    var label: String { SeriesDisplayNames.shortName(for: rawValue) }

    /// The order used for the marks under a date.
    static let markOrder: [Series] = [.f1, .gtwc, .imsa, .wec, .indycar, .nascar]

    /// The person's order from what was saved. Leaves out what we do not know, and adds what is missing at the end.
    static func order(from saved: [String]) -> [Series] {
        var order: [Series] = []
        for series in saved.compactMap(Series.init(rawValue:)) + allCases where !order.contains(series) { order.append(series) }
        return order
    }
}
