//
//  LiveComponents.swift
//  Staccata
//

import SwiftUI

/// A dot with a ring that grows and fades every two seconds.
struct PulsingDot: View {
    var color = Color(.brandAccent)
    var size: CGFloat = 9
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .background {
                if !reduceMotion {
                    KeyframeAnimator(initialValue: 0.0, repeating: true) { progress in
                        Circle()
                            .fill(color.opacity(0.45 * (1 - progress)))
                            .padding(-7 * progress)
                    } keyframes: { _ in
                        CubicKeyframe(1, duration: 2)
                    }
                }
            }
            .accessibilityHidden(true)
    }
}

/// The one filled red badge in the app.
struct LiveBadge: View {
    @ScaledMetric(relativeTo: .footnote) private var height = 26.0

    var body: some View {
        HStack(spacing: 6) {
            PulsingDot(color: .white, size: 7)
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
        case panel, page

        var barWidth: CGFloat { self == .panel ? 2 : 2.4 }
        var height: CGFloat { self == .panel ? 10 : 12 }
        var currentHeight: CGFloat { self == .panel ? 18 : 22 }
    }

    let done: Int
    let total: Int
    let size: Size
    let label: String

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
                    with: .color(Color(.brandAccent).opacity(index < done ? 1 : 0.26))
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

/// The spread at the finish: one stick per car, placed by its gap to the winner.
struct GapSticks: View {
    struct Style {
        let firstHeight: CGFloat
        let podiumHeight: CGFloat
        let otherHeight: CGFloat
        let firstColor: Color
        let podiumColor: Color
        let otherColor: Color
        let baseline: Color
    }

    let gaps: [Double]
    let style: Style

    var body: some View {
        Canvas { context, size in
            guard let largest = gaps.max(), largest > 0 else { return }
            let baseline = CGRect(x: 0, y: size.height - 0.5, width: size.width, height: 0.5)
            context.fill(Path(baseline), with: .color(style.baseline))
            for (index, gap) in gaps.enumerated().reversed() {
                let height = index == 0 ? style.firstHeight : index < 3 ? style.podiumHeight : style.otherHeight
                let color = index == 0 ? style.firstColor : index < 3 ? style.podiumColor : style.otherColor
                let stick = CGRect(
                    x: gap / largest * (size.width - 3),
                    y: size.height - 0.5 - height,
                    width: 3,
                    height: height
                )
                context.fill(Path(roundedRect: stick, cornerRadius: 1.5), with: .color(color))
            }
        }
        .frame(height: style.firstHeight + 0.5)
        .accessibilityHidden(true)
    }
}

#Preview("Live pieces, light") { LiveComponentSamples() }
#Preview("Live pieces, dark") { LiveComponentSamples().preferredColorScheme(.dark) }

private struct LiveComponentSamples: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            LiveBadge()
            PulsingDot()
            ProgressTicks(done: 32, total: 71, size: .panel, label: "Lap 32 of 71")
            ProgressTicks(done: 70, total: 72, size: .page, label: "49 min left")
            HStack { TyreBadge(tyre: .medium); TyreBadge(tyre: .hard); TyreBadge(tyre: .soft) }
            GapSticks(
                gaps: [0, 6.3, 23.4, 24.3, 26.6, 49.2],
                style: .init(
                    firstHeight: 34, podiumHeight: 26, otherHeight: 16,
                    firstColor: Color(.seriesF1), podiumColor: Color(.seriesF1),
                    otherColor: Color(.inkTertiary), baseline: Color(.hairline)
                )
            )
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.appBackground))
    }
}
