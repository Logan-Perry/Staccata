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
        Image("timeline-bar-\(series.rawValue.lowercased())")
            .resizable(capInsets: EdgeInsets(top: 0, leading: 40, bottom: 0, trailing: 40))
            .frame(width: to - from + 44, height: 76)
            .offset(x: from - 22, y: middle - 38)
            // Only the row is tapped, not the shadow over its neighbors.
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The same bar from the left edge of the text, as long as its share of the largest value.
struct ShareBar: View {
    let series: Series
    let share: Double
    /// From the top of this view to the middle of the bar.
    let middle: CGFloat
    let height: CGFloat

    var body: some View {
        GeometryReader { proxy in
            TimelineBar(series: series, from: 0, to: max(36, proxy.size.width * min(1, max(0, share))), middle: middle)
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}
