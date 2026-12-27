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
