//
//  ShelfDock.swift
//  Staccata
//

import CoreGraphics

/// Where the series helmets on News are while the page scrolls. They start as a row of large helmets with
/// names, and shrink into a small glass bar at the top left.
///
/// Pure math, driven only by the scroll position, like `HeroDock`. All places are measured from the top left
/// of the screen.
nonisolated struct ShelfDock: Equatable {
    /// The top safe area, without any bar.
    var safeTop: CGFloat
    /// The width of the content.
    var width: CGFloat
    /// Where the top of the row of helmets rests.
    var restTop: CGFloat
    /// How many series are followed.
    var count: Int

    /// The size of a helmet and its name at rest, and of the button that is left in the bar.
    static let restHeight: CGFloat = 92
    static let docked: CGFloat = 44
    /// The helmet picture is 102 x 100.
    static let pictureRatio: CGFloat = 100 / 102

    struct Cell: Equatable {
        /// The whole button.
        var frame: CGRect
        /// The helmet, measured from the top left of the button.
        var picture: CGRect
        /// The fill behind a chosen helmet, measured the same way.
        var fill: CGRect
        var fillRadius: CGFloat
    }

    /// Fewer series keep the same size and start from the left.
    private var restWidth: CGFloat { (width - 40) / CGFloat(max(5, count)) }

    /// The glass bar behind the small helmets.
    var bar: CGRect { CGRect(x: 16, y: safeTop, width: Self.docked * CGFloat(count) + 12, height: Self.docked) }
    func barOpacity(at y: CGFloat) -> CGFloat { Self.smooth((y - 40) / 40) }

    /// The names and the large "News" title are gone before anything gets close to them.
    func nameOpacity(at y: CGFloat) -> CGFloat { min(1, max(0, (30 - y) / 22)) }
    func titleOpacity(at y: CGFloat) -> CGFloat { min(1, max(0, (22 - y) / 22)) }

    /// `y` is how far the page has scrolled from rest. Pulling the page down gives a negative number.
    func cell(_ index: Int, at y: CGFloat) -> Cell {
        // Sideways and size come first, and going up comes last, so nothing touches the profile button.
        let step = shrink(at: y)
        let i = CGFloat(index)
        let rides = restTop - min(max(y, -200), restTop - safeTop)
        let size = CGSize(width: Self.mix(restWidth, Self.docked, step), height: Self.mix(Self.restHeight, Self.docked, step))
        let picture = Self.mix(63, 33, step)
        let side = Self.mix(2, 4, step)
        let edge = Self.mix(0, 4, step)
        return Cell(
            frame: CGRect(
                origin: CGPoint(
                    x: Self.mix(20 + restWidth * i, 22 + Self.docked * i, step),
                    y: Self.mix(rides, safeTop, rise(at: y))
                ),
                size: size
            ),
            picture: CGRect(
                x: (size.width - picture) / 2 + 0.5, y: Self.mix(4, 5.8, step),
                width: picture, height: picture * Self.pictureRatio
            ),
            fill: CGRect(x: side, y: edge, width: size.width - 2 * side, height: size.height - 2 * edge),
            fillRadius: Self.mix(22, 18, step)
        )
    }

    /// Both go from 0 at rest to 1 in the bar.
    private func shrink(at y: CGFloat) -> CGFloat { Self.smooth(y / 60) }
    private func rise(at y: CGFloat) -> CGFloat { Self.smooth((y - 8) / 84) }

    /// The scroll distance at which every helmet is in the bar.
    static let end: CGFloat = 92

    private static func mix(_ a: CGFloat, _ b: CGFloat, _ step: CGFloat) -> CGFloat { a + (b - a) * step }

    private static func smooth(_ value: CGFloat) -> CGFloat {
        let t = min(1, max(0, value))
        return t * t * (3 - 2 * t)
    }
}
