//
//  TimelineBar.swift
//  Staccata
//

import SwiftUI

/// The picture has 22 of empty space at each side, for its shadow.
struct TimelineBar: View {
    let series: Series
    let from: CGFloat
    let to: CGFloat
    let middle: CGFloat

    var body: some View {
        SeriesPicture(name: "timeline-bar-\(series.rawValue.lowercased())", series: series) {
            $0.resizable(capInsets: EdgeInsets(top: 0, leading: 40, bottom: 0, trailing: 40))
        }
        .frame(width: to - from + 44, height: 76)
        .offset(x: from - 22, y: middle - 38)
        // Only the row is tapped, not the shadow over its neighbors.
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
