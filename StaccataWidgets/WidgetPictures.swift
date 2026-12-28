//
//  WidgetPictures.swift
//  StaccataWidgets
//

import SwiftUI

/// A track from the small copies of our pictures. A larger picture can stop a Live Activity from starting.
struct WidgetTrack: View {
    /// `mini` is for up to 44 points, `small` for up to 140.
    enum Size: String { case mini, small, big }

    /// "circuit-austria", as in the data.
    let circuit: String?
    let size: Size
    let width: CGFloat

    var body: some View {
        if let circuit {
            Image("\(size.rawValue)-\(circuit)")
                .resizable()
                .scaledToFit()
                .frame(width: width, height: width * 3 / 4)
                .accessibilityHidden(true)
        }
    }
}

/// The helmet of a series, from the small pictures.
struct WidgetHelmet: View {
    let paint: HelmetPaint
    let width: CGFloat

    var body: some View {
        ZStack {
            Image("small-helmet-body-\(paint.body.rawValue)").resizable().scaledToFit()
            Image("small-helmet-stripe-\(paint.stripe.rawValue)").resizable().scaledToFit()
        }
        .frame(width: width, height: width * 3 / 4)
        .accessibilityHidden(true)
    }
}
