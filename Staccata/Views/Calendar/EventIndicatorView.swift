//
//  EventIndicatorView.swift
//  Staccata
//

import SwiftUI

/// The marks under a date. They morph continuously with the sheet progress:
/// dots (≤ 1) → pills (2) → event cards (3).
///
/// Each session gets one rounded rectangle whose frame and corner radius are interpolated between
/// its dot, pill and card shapes, so in-between states are real shapes, not a crossfade.
struct EventIndicatorView: View {
    private typealias M = CalendarMetrics

    let sessions: [RaceSession]
    let progress: CGFloat
    let cellWidth: CGFloat
    let cardCapacity: Int
    /// Days outside the displayed month draw their marks faded.
    var isDimmed = false

    /// With Increase Contrast on, faded marks are less faded.
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let slotCount = min(sessions.count, M.maxDots)
        // Only dots (and the start of the dots → pills morph) overlap, so only they need gaps.
        let needsGaps = progress < 2
        ZStack(alignment: .top) {
            ForEach(0..<slotCount, id: \.self) { index in
                // Each later shape first paints a thin background-colored outline over the ones
                // beneath it, so overlapping dots read as separate circles instead of one blob.
                // Painting (rather than erasing with a blend mode) keeps everything in one cheap
                // layer instead of an offscreen pass per day on every animation frame.
                if index > 0 && needsGaps {
                    gapOutline(at: index)
                }
                slot(at: index)
            }
        }
        .frame(width: cellWidth, alignment: .top)
    }

    /// Opaque, so overlapping shapes never stack into a darker spot, even when faded.
    private func fillColor(at index: Int) -> Color {
        let color = CalendarStyle.color(for: sessions[min(index, sessions.count - 1)].seriesID)
        guard isDimmed else { return color }
        let opacity = contrast == .increased ? M.outsideMonthIndicatorOpacityIncreasedContrast : M.outsideMonthIndicatorOpacity
        return color.mix(with: Color(.systemBackground), by: 1 - opacity)
    }

    // MARK: Slots

    /// The current frame and opacity of a slot, morphing dot → pill → card with the progress.
    private func slotState(at index: Int) -> (frame: IndicatorFrame, opacity: Double) {
        let p = min(max(progress, 0), 3)
        let dot = dotFrame(at: index)
        let pill = pillFrame(at: index)
        let card = cardFrame(at: index)

        if p <= 1 {
            return (dot, 1)
        } else if p <= 2 {
            let t = p - 1
            if let pill {
                return (dot.interpolated(to: pill, t), 1)
            }
            // Only two pills fit. The third dot fades out.
            return (dot, 1 - t)
        } else {
            let t = p - 2
            if let pill, let card {
                return (pill.interpolated(to: card, t), 1)
            } else if let pill {
                return (pill, 1 - t)
            }
            return (dot, 0)
        }
    }

    /// A slightly larger copy of slot `index`'s shape, in the background color, drawn over the shapes beneath it.
    private func gapOutline(at index: Int) -> some View {
        let (frame, opacity) = slotState(at: index)
        let gap = M.dotKnockoutWidth
        return RoundedRectangle(cornerRadius: frame.cornerRadius + gap, style: .continuous)
            .fill(Color(.systemBackground))
            .frame(width: frame.width + 2 * gap, height: frame.height + 2 * gap)
            .offset(x: frame.x, y: frame.y - gap)
            .opacity(opacity)
    }

    private func slot(at index: Int) -> some View {
        let p = min(max(progress, 0), 3)
        let (frame, opacity) = slotState(at: index)
        let card = cardFrame(at: index)

        // Card text fades in over the last part of the pills → cards morph.
        let textOpacity = min(max((p - 2.45) / 0.55, 0), 1)

        return RoundedRectangle(cornerRadius: frame.cornerRadius, style: .continuous)
            .fill(fillColor(at: index))
            .overlay(alignment: .topLeading) {
                // Only clip when there's text to clip, so plain dots and pills stay cheap.
                if textOpacity > 0, card != nil {
                    cardLabel(at: index)
                        .opacity(textOpacity)
                        .clipShape(.rect(cornerRadius: frame.cornerRadius, style: .continuous))
                }
            }
            .frame(width: frame.width, height: frame.height)
            .offset(x: frame.x, y: frame.y)
            .opacity(opacity)
    }

    @ViewBuilder
    private func cardLabel(at index: Int) -> some View {
        let shownCards = min(sessions.count, cardCapacity)
        let isOverflowCard = sessions.count > cardCapacity && index == shownCards - 1

        VStack(alignment: .leading, spacing: 0) {
            if isOverflowCard {
                let hiddenCount = sessions.count - shownCards + 1
                Text("+\(hiddenCount) more")
                    .font(.system(size: M.cardTitleFontSize, weight: .semibold))
            } else {
                let session = sessions[index]
                Text(session.name)
                    .font(.system(size: M.cardTitleFontSize, weight: .semibold))
                Text(CalendarFormatters.compactTime(session.start))
                    .font(.system(size: M.cardTimeFontSize))
                    .opacity(0.75)
            }
        }
        .lineLimit(1)
        .truncationMode(.tail)
        .foregroundStyle(.white)
        .padding(.horizontal, 4)
        .padding(.vertical, 2.5)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    // MARK: Shape frames

    private func dotFrame(at index: Int) -> IndicatorFrame {
        let count = min(sessions.count, M.maxDots)
        let x = (CGFloat(index) - CGFloat(count - 1) / 2) * M.dotSpacing
        return IndicatorFrame(x: x, y: 0, width: M.dotDiameter, height: M.dotDiameter, cornerRadius: M.dotDiameter / 2)
    }

    private func pillFrame(at index: Int) -> IndicatorFrame? {
        guard index < min(sessions.count, M.maxPills) else { return nil }
        return IndicatorFrame(
            x: 0,
            y: CGFloat(index) * (M.pillHeight + M.pillSpacing),
            width: cellWidth * M.pillWidthFraction,
            height: M.pillHeight,
            cornerRadius: M.pillHeight / 2
        )
    }

    private func cardFrame(at index: Int) -> IndicatorFrame? {
        guard index < min(sessions.count, cardCapacity) else { return nil }
        return IndicatorFrame(
            x: 0,
            y: CGFloat(index) * (M.cardHeight + M.cardSpacing),
            width: max(cellWidth - 2 * M.cardHorizontalInset, 0),
            height: M.cardHeight,
            cornerRadius: M.cardCornerRadius
        )
    }
}

/// Position and size of one indicator shape, relative to the top center of the indicator area.
private struct IndicatorFrame {
    var x: CGFloat
    var y: CGFloat
    var width: CGFloat
    var height: CGFloat
    var cornerRadius: CGFloat

    func interpolated(to other: IndicatorFrame, _ t: CGFloat) -> IndicatorFrame {
        func mix(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * t }
        return IndicatorFrame(
            x: mix(x, other.x),
            y: mix(y, other.y),
            width: mix(width, other.width),
            height: mix(height, other.height),
            cornerRadius: mix(cornerRadius, other.cornerRadius)
        )
    }
}

#Preview("Dots, zoomed", traits: .sizeThatFitsLayout) {
    let sessions = (0..<3).map { index in
        RaceSession(
            id: "preview-\(index)",
            weekendId: "preview",
            seriesID: "F1",
            name: "Session \(index + 1)",
            kind: .race,
            start: FixedDateProvider.defaultDate,
            timeConfirmed: true,
            trackId: nil
        )
    }
    HStack(spacing: 0) {
        ForEach(1...3, id: \.self) { count in
            EventIndicatorView(
                sessions: Array(sessions.prefix(count)),
                progress: 1,
                cellWidth: 24,
                cardCapacity: 2
            )
        }
    }
    .frame(height: 10)
    .scaleEffect(8)
    .frame(width: 600, height: 100)
}
