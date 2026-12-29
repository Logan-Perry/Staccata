//
//  OnboardingLayout.swift
//  Staccata
//

import CoreGraphics

/// Where everything of the onboarding is. The scene is laid out on the design's screen and made to fit above the panel.
nonisolated struct OnboardingLayout: Equatable {
    static let design = CGSize(width: 402, height: 874)
    /// The main button, from the bottom of the screen.
    static let buttonBottom: CGFloat = 82, buttonHeight: CGFloat = 56
    /// Between the end of the content and the button.
    static let gap: CGFloat = 6
    /// What always stays free above the panel, when large text makes it grow.
    private static let leastScene: CGFloat = 270
    /// The scene begins under the buttons at the top.
    private static let designTop: CGFloat = 106

    let size: CGSize
    let safeTop: CGFloat
    /// How high the panel is on the design's screen, and how high its content is really.
    let planned: CGFloat
    let content: CGFloat

    /// The middle of the buttons at the top.
    var barCenter: CGFloat { safeTop + 20 }

    var panel: CGFloat {
        let most = max(min(planned, size.height - barCenter - 40), size.height - Self.leastScene)
        return min(most, max(planned, content + Self.gap + Self.buttonHeight + Self.buttonBottom))
    }

    /// The room for the content of the panel. When it is higher than this, it scrolls.
    var contentRoom: CGFloat { max(0, panel - Self.gap - Self.buttonHeight - Self.buttonBottom) }

    private var top: CGFloat { barCenter + 24 }
    private var designHeight: CGFloat { Self.design.height - planned - Self.designTop }

    var scale: CGFloat { min(size.width / Self.design.width, max(0.1, size.height - panel - top) / designHeight) }

    /// The top left corner of the design's scene.
    var origin: CGPoint {
        CGPoint(x: (size.width - Self.design.width * scale) / 2, y: (top + size.height - panel - (designHeight + 2 * Self.designTop) * scale) / 2)
    }

    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: origin.x + x * scale, y: origin.y + y * scale) }
}

/// A place on a track, as fractions of its picture.
nonisolated extension Array where Element == CGPoint {
    /// `part` is how far around the lap, and can be more than 1.
    func point(at part: Double) -> CGPoint {
        guard count > 1 else { return first ?? .zero }
        let raw = (part - part.rounded(.down)) * Double(count), index = Int(raw) % count, rest = raw - raw.rounded(.down)
        let from = self[index], to = self[(index + 1) % count]
        return CGPoint(x: from.x + (to.x - from.x) * rest, y: from.y + (to.y - from.y) * rest)
    }

    /// The part of the lap between two places, for a picture of this size.
    func trail(from start: Double, to end: Double, in size: CGSize) -> [CGPoint] {
        guard count > 1, end > start else { return [] }
        let steps = Swift.max(1, Int((end - start) * Double(count)))
        return (0...steps).map { step in
            let point = point(at: Swift.min(0.99999, start + (end - start) * Double(step) / Double(steps)))
            return CGPoint(x: point.x * size.width, y: point.y * size.height)
        }
    }
}
