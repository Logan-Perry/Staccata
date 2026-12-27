//
//  SeriesMark.swift
//  Staccata
//

import SwiftUI

/// A small shape that tells the series apart without relying on color.
struct SeriesMark: View {
    let series: Series
    var size: CGFloat = 11
    var color: Color?

    var body: some View {
        SeriesMarkShape(series: series)
            .fill(color ?? series.color)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

private struct SeriesMarkShape: Shape {
    let series: Series

    nonisolated func path(in rect: CGRect) -> Path {
        // Drawn in a 10 x 10 box, then scaled.
        var path = Path()
        switch series {
        case .f1:
            path.addEllipse(in: CGRect(x: 0.4, y: 0.4, width: 9.2, height: 9.2))
        case .wec:
            path.addRoundedRect(in: CGRect(x: 0.7, y: 0.7, width: 8.6, height: 8.6), cornerSize: CGSize(width: 1.4, height: 1.4))
        case .imsa:
            path.addLines([CGPoint(x: 5, y: 0), CGPoint(x: 10, y: 5), CGPoint(x: 5, y: 10), CGPoint(x: 0, y: 5)])
            path.closeSubpath()
        case .indycar:
            path.addLines([CGPoint(x: 5, y: 0.6), CGPoint(x: 9.8, y: 9.4), CGPoint(x: 0.2, y: 9.4)])
            path.closeSubpath()
        case .gtwc:
            path = Path(ellipseIn: CGRect(x: 1.5, y: 1.5, width: 7, height: 7)).strokedPath(StrokeStyle(lineWidth: 2.6))
        }
        let scale = min(rect.width, rect.height) / 10
        return path.applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: scale, y: scale))
    }
}

/// Stands in for a circuit that has no picture.
struct FallbackCircuit: View {
    let series: Series
    var radius: CGFloat = 14

    var body: some View {
        RoundedRectangle.card(radius)
            .fill(series.color)
            .overlay {
                GeometryReader { proxy in
                    SeriesMark(series: series, size: proxy.size.height / 3, color: series.onColor)
                        .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                }
            }
            .accessibilityHidden(true)
    }
}

/// A 4:3 circuit or number picture at a given width, or the fallback tile when there is none.
struct CircuitPicture: View {
    let name: String?
    let series: Series
    /// `nil` takes the width it is offered.
    let width: CGFloat?
    var fallbackRadius: CGFloat = 14
    /// Set when a page can grow out of this picture.
    var trackKey: String?

    var body: some View {
        if let name {
            TrackPicture(name: name, key: trackKey)
                .frame(width: width)
        } else {
            FallbackCircuit(series: series, radius: fallbackRadius)
                .aspectRatio(4 / 3, contentMode: .fit)
                .frame(width: width)
        }
    }
}

/// The circuit as the hero of a page, running a little off both sides of the screen.
struct CircuitHero: View {
    let name: String?
    let series: Series
    /// Set when a page can grow out of this picture.
    var trackKey: String?
    @Environment(\.pageTrackKey) private var pageTrackKey

    var body: some View {
        if let name {
            TrackPicture(name: name, key: trackKey ?? pageTrackKey)
                .padding(.horizontal, -Theme.circuitBleed)
        } else {
            FallbackCircuit(series: series, radius: 32)
                .frame(width: 220, height: 150)
                .frame(maxWidth: .infinity)
        }
    }
}

#Preview("Marks, light") { SeriesMarkSamples() }
#Preview("Marks, dark") { SeriesMarkSamples().preferredColorScheme(.dark) }

private struct SeriesMarkSamples: View {
    var body: some View {
        VStack(spacing: 20) {
            ForEach(Series.allCases) { series in
                HStack(spacing: 20) {
                    SeriesMark(series: series, size: 8)
                    SeriesMark(series: series, size: 14)
                    SeriesMark(series: series, size: 40)
                    FallbackCircuit(series: series).frame(width: 76, height: 57)
                    Text(series.label)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.appBackground))
    }
}
