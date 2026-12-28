//
//  WidgetPictures.swift
//  StaccataWidgets
//

import SwiftUI
import WidgetKit

/// A track from the small copies of our pictures. A larger picture can stop a Live Activity from starting.
struct WidgetTrack: View {
    /// `mini` is for up to 44 points, `small` for up to 140, `big` for more.
    enum Size: String { case mini, small, big }

    /// "circuit-austria", as in the data.
    let circuit: String?
    let size: Size
    let width: CGFloat

    var body: some View {
        if let circuit {
            Image("\(size.rawValue)-\(circuit)")
                .resizable()
                // Clear and tinted Home Screens have no colors.
                .widgetAccentedRenderingMode(.desaturated)
                .frame(width: width, height: width * 3 / 4)
                .accessibilityHidden(true)
        }
    }
}

/// A helmet in two colors, from the small pictures.
struct WidgetHelmet: View {
    let paint: HelmetPaint
    let width: CGFloat

    var body: some View {
        ZStack {
            Image("small-helmet-body-\(paint.body.rawValue)").resizable().widgetAccentedRenderingMode(.desaturated)
            Image("small-helmet-stripe-\(paint.stripe.rawValue)").resizable().widgetAccentedRenderingMode(.desaturated)
        }
        .frame(width: width, height: width * 3 / 4)
        .accessibilityHidden(true)
    }
}

/// The small helmet of a series at the left of a row.
struct MiniHelmet: View {
    let series: Series

    var body: some View {
        Image("mini-helmet-small-\(series.rawValue.lowercased())")
            .resizable()
            .widgetAccentedRenderingMode(.desaturated)
            .frame(width: 28, height: 28 * 82 / 84)
            .accessibilityHidden(true)
    }
}

/// A race as a bar. The same picture as in the app, a little smaller.
struct WidgetBar: View {
    let series: Series
    let from: CGFloat
    let to: CGFloat
    let middle: CGFloat
    private static let scale: CGFloat = 0.64

    var body: some View {
        // The picture has 22 of empty space at each side, for its shadow.
        Image("small-timeline-bar-\(series.rawValue.lowercased())")
            .resizable(capInsets: EdgeInsets(top: 0, leading: 40, bottom: 0, trailing: 40))
            .widgetAccentedRenderingMode(.desaturated)
            .frame(width: (to - from) / Self.scale + 44, height: 76)
            .scaleEffect(Self.scale)
            .position(x: (from + to) / 2, y: middle)
            .accessibilityHidden(true)
    }
}

/// The outline of a track for the Lock Screen, which has no room for pictures.
struct TrackOutline: Shape {
    /// Fractions of a picture that is this many times as wide as it is high.
    let points: [CGPoint]
    let aspect: CGFloat

    private static let flat = load("circuit-paths"), upright = load("hero-paths")

    private static func load(_ name: String) -> [String: [CGPoint]] {
        let file: CircuitPathsFile? = try? BundledJSON.load(name)
        return file?.circuits ?? [:]
    }

    init(circuit: String?, isUpright: Bool = false) {
        let name = circuit?.replacingOccurrences(of: "circuit-", with: "") ?? ""
        points = (isUpright ? Self.upright : Self.flat)[name] ?? []
        aspect = isUpright ? 402 / 420 : 4 / 3
    }

    func path(in rect: CGRect) -> Path {
        let scaled = points.map { CGPoint(x: $0.x * aspect, y: $0.y) }
        guard let left = scaled.map(\.x).min(), let right = scaled.map(\.x).max(),
              let top = scaled.map(\.y).min(), let bottom = scaled.map(\.y).max(), right > left, bottom > top
        else { return Path() }
        let scale = min(rect.width / (right - left), rect.height / (bottom - top))
        let x = rect.midX - (left + right) / 2 * scale, y = rect.midY - (top + bottom) / 2 * scale
        return Path { path in
            path.addLines(scaled.map { CGPoint(x: $0.x * scale + x, y: $0.y * scale + y) })
            path.closeSubpath()
        }
    }
}
