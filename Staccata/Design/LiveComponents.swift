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

/// Upright bars that show how much of the race is done.
struct ProgressTicks: View {
    enum Size {
        case today, page

        var barWidth: CGFloat { self == .today ? 2 : 2.4 }
        var height: CGFloat { self == .today ? 7 : 12 }
        var currentHeight: CGFloat { self == .today ? 13 : 22 }
    }

    let done: Int
    let total: Int
    let size: Size
    let label: String
    var color = Color(.brandAccent)

    var body: some View {
        Canvas { context, canvasSize in
            guard total > 1 else { return }
            let step = (canvasSize.width - size.barWidth) / CGFloat(total - 1)
            for index in 0..<total {
                let height = index == done - 1 ? size.currentHeight : size.height
                let bar = CGRect(
                    x: CGFloat(index) * step,
                    y: canvasSize.height - height,
                    width: size.barWidth,
                    height: height
                )
                context.fill(
                    Path(roundedRect: bar, cornerRadius: size.barWidth / 2),
                    with: .color(color.opacity(index < done ? 1 : 0.26))
                )
            }
        }
        .frame(height: size.currentHeight)
        .accessibilityElement()
        .accessibilityLabel(label)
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
            ProgressTicks(done: 32, total: 71, size: .today, label: "Lap 32 of 71")
            ProgressTicks(done: 70, total: 72, size: .page, label: "49 min left")
            HStack { TyreBadge(tyre: .medium); TyreBadge(tyre: .hard); TyreBadge(tyre: .soft) }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.appBackground))
    }
}
