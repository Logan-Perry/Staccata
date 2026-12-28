//
//  PositionBall.swift
//  Staccata
//

import SwiftUI

/// A position as a white ball. It looks like the numbered cars on the live tracks, so drivers can be found there.
struct PositionBall: View {
    let position: Int
    @ScaledMetric private var size: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    init(position: Int, size: CGFloat = 28) {
        self.position = position
        _size = ScaledMetric(wrappedValue: size, relativeTo: .subheadline)
    }

    var body: some View {
        Text("\(position)")
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.7)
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
