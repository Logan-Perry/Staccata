//
//  LiveComponents.swift
//  Staccata
//

import SwiftUI

/// A small label such as "LIVE" or "TODAY".
struct Chip: View {
    let text: String
    var isLive = false
    var height: CGFloat = 26
    @ScaledMetric(relativeTo: .footnote) private var scale = 1.0

    /// The one filled red chip in the app.
    static var live: Chip { Chip(text: "LIVE", isLive: true) }

    var body: some View {
        Text(text)
            .font(.footnote.bold())
            .foregroundStyle(isLive ? .white : Color(.ink))
            .padding(.horizontal, 9)
            .frame(height: height * scale)
            .background(isLive ? Color(.brandRed) : Color(.surfaceFill), in: RoundedRectangle.card(8))
            .fixedSize()
            // VoiceOver would spell out capitals.
            .accessibilityLabel(text.capitalized)
    }
}

/// The letter of the tyre a car is on, in a small white square.
struct TyreBadge: View {
    let tyre: Tyre
    @ScaledMetric(relativeTo: .caption) private var height = 18.0

    var body: some View {
        Text(tyre.rawValue)
            .font(.caption.bold())
            // Dark on white in dark mode too, like the position.
            .foregroundStyle(Color(.ink))
            .frame(width: height * 20 / 18, height: height)
            .background(.white, in: RoundedRectangle.card(5))
            .overlay { RoundedRectangle.card(5).strokeBorder(Color(.hairline), lineWidth: 1) }
            .environment(\.colorScheme, .light)
            .accessibilityElement()
            .accessibilityLabel("On \(tyre.name) tires")
    }
}

extension Tyre {
    var color: Color {
        switch self {
        case .hard: Color(.tyreHard)
        case .medium: Color(.tyreMedium)
        case .soft: Color(.tyreSoft)
        }
    }
}

#Preview("Live pieces, light") { LiveComponentSamples() }
#Preview("Live pieces, dark") { LiveComponentSamples().preferredColorScheme(.dark) }

private struct LiveComponentSamples: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            HStack { Chip.live; Chip(text: "TODAY") }
            HStack { TyreBadge(tyre: .medium); TyreBadge(tyre: .hard); TyreBadge(tyre: .soft) }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.appBackground))
    }
}
