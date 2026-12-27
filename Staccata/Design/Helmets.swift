//
//  Helmets.swift
//  Staccata
//

import SwiftUI

/// A helmet in any two of the seven colors: the body, and the stripe on top of it in the same frame.
struct PaintedHelmet: View {
    let paint: HelmetPaint

    var body: some View {
        ZStack {
            Image("helmet-body-\(paint.body.rawValue)").resizable().scaledToFit()
            Image("helmet-stripe-\(paint.stripe.rawValue)").resizable().scaledToFit()
        }
        .accessibilityHidden(true)
    }
}

/// The same helmet for the round button, already centered in its picture.
struct ButtonHelmet: View {
    let paint: HelmetPaint

    var body: some View {
        ZStack {
            Image("helmet-button-body-\(paint.body.rawValue)").resizable().scaledToFit()
            Image("helmet-button-stripe-\(paint.stripe.rawValue)").resizable().scaledToFit()
        }
        .frame(width: 44, height: 44)
        .accessibilityHidden(true)
    }
}

/// The small helmet of a series at the left of a row.
struct SmallHelmet: View {
    let series: Series
    var width: CGFloat = 28

    var body: some View {
        Image("helmet-small-\(series.rawValue.lowercased())")
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .accessibilityHidden(true)
    }
}

extension Series {
    /// The big helmet of a series has a white stripe.
    var helmet: HelmetPaint {
        let body: HelmetColor = switch self {
        case .f1: .red
        case .wec: .blue
        case .imsa: .green
        case .indycar: .purple
        case .gtwc: .gold
        }
        return HelmetPaint(body: body, stripe: .white)
    }
}

extension HelmetColor {
    /// The color of its dot.
    var color: Color {
        let (red, green, blue): (Double, Double, Double) = switch self {
        case .black: (29, 28, 30)
        case .red: (225, 35, 15)
        case .gold: (242, 165, 21)
        case .green: (19, 161, 132)
        case .blue: (31, 111, 224)
        case .purple: (138, 79, 224)
        case .white: (241, 240, 238)
        }
        return Color(red: red / 255, green: green / 255, blue: blue / 255)
    }
}

/// Paints the helmet and its stripe. A tap on a color paints at once.
struct HelmetPicker: View {
    private enum Part { case body, stripe }

    @State private var part = Part.body
    @ScaledMetric(relativeTo: .body) private var dot = 28.0
    @Environment(AppModel.self) private var app

    private var chosen: HelmetColor { part == .body ? app.settings.helmet.body : app.settings.helmet.stripe }

    var body: some View {
        VStack(spacing: 6) {
            SegmentBar(segments: [(Part.body, "Helmet"), (.stripe, "Stripe")], selection: $part)
                .padding(.horizontal, Theme.margin)
            HStack(spacing: 0) {
                ForEach(HelmetColor.allCases) { color in
                    Button { paint(color) } label: {
                        Circle()
                            .fill(color.color)
                            // Black and white would be hard to see on a panel of the same color.
                            .overlay { Circle().strokeBorder(Color(.hairline), lineWidth: 1) }
                            .frame(width: min(dot, 36), height: min(dot, 36))
                            .padding(4)
                            .overlay { Circle().strokeBorder(Color(.ink), lineWidth: color == chosen ? 2 : 0) }
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(color.rawValue.capitalized), \(part == .body ? "helmet" : "stripe") color")
                    .accessibilityAddTraits(color == chosen ? .isSelected : [])
                }
            }
            .padding(.horizontal, 11)
        }
        .sensoryFeedback(.selection, trigger: app.settings.helmet)
    }

    private func paint(_ color: HelmetColor) {
        withAnimation(.easeInOut(duration: 0.25)) {
            if part == .body { app.settings.helmet.body = color } else { app.settings.helmet.stripe = color }
        }
    }
}

/// Your helmet in a scene. A new color fades over the old one.
struct YourHelmet: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        let paint = app.settings.helmet
        ZStack {
            Image("helmet-body-\(paint.body.rawValue)").resizable().scaledToFit().id(paint.body).transition(.opacity)
            Image("helmet-stripe-\(paint.stripe.rawValue)").resizable().scaledToFit().id("stripe-\(paint.stripe.rawValue)").transition(.opacity)
        }
        .frame(width: 358, height: 267)
        .accessibilityElement()
        .accessibilityLabel("Your helmet, \(paint.body.rawValue) with a \(paint.stripe.rawValue) stripe")
    }
}
