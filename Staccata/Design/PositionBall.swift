//
//  PositionBall.swift
//  Staccata
//

import SwiftUI

/// A position as a white ball. It looks like the numbered cars on the live tracks, so drivers can be found there.
struct PositionBall: View {
    let position: Int
    @ScaledMetric(relativeTo: .footnote) private var size = 25.0
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text("\(position)")
            .font(.footnote.bold())
            // Black on white in dark mode too, like the cars.
            .foregroundStyle(Color(.ink))
            .environment(\.colorScheme, .light)
            .frame(width: size, height: size)
            .background {
                Circle()
                    .fill(.white)
                    .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.2), radius: 3, y: 2)
            }
    }
}
