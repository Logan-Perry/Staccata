//
//  LiveComponents.swift
//  Staccata
//

import SwiftUI

/// A still dot that marks something live.
struct LiveDot: View {
    var color = Color(.brandAccent)
    var size: CGFloat = 9

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// The one filled red badge in the app.
struct LiveBadge: View {
    @ScaledMetric(relativeTo: .footnote) private var height = 26.0

    var body: some View {
        HStack(spacing: 6) {
            LiveDot(color: .white, size: 7)
            Text("Live")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
        }
        .padding(.leading, 9)
        .padding(.trailing, 11)
        .frame(height: height)
        .background(Color(.brandRed), in: .capsule)
        .fixedSize()
        .accessibilityElement(children: .combine)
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

/// The tyre a car is on.
struct TyreBadge: View {
    let tyre: Tyre

    var body: some View {
        ZStack {
            Circle().fill(Color(.tyreBadge))
            Circle()
                .stroke(tyre.color, lineWidth: 2.2)
                .frame(width: 19.6, height: 19.6)
            Text(tyre.rawValue)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: 26, height: 26)
        .accessibilityElement()
        .accessibilityLabel("On \(tyre.name) tyres")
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
            LiveBadge()
            LiveDot()
            ProgressTicks(done: 32, total: 71, size: .today, label: "Lap 32 of 71")
            ProgressTicks(done: 70, total: 72, size: .page, label: "49 min left")
            HStack { TyreBadge(tyre: .medium); TyreBadge(tyre: .hard); TyreBadge(tyre: .soft) }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.appBackground))
    }
}
