//
//  HeroDock.swift
//  Staccata
//

import CoreGraphics

/// Where the big track on Today is while the page scrolls. It rides up with the page, gets squeezed by
/// the timeline below it, and then parks in the small bar at the top.
///
/// Pure math, driven only by the scroll position. Nothing here runs on a clock, so it works the same in
/// both directions. All places are in the page's own space, measured from the top of the screen.
nonisolated struct HeroDock: Equatable {
    /// The top safe area, without any bar.
    var safeTop: CGFloat
    /// Half the width of the content. The track rests centered on it.
    var centerX: CGFloat
    /// The size of the drawn track at rest, without the empty space around it in its picture.
    var trackSize: CGSize
    /// Where the top of the drawn track rests.
    var trackTop: CGFloat
    /// Where the "Your Sunday" heading rests.
    var timelineTop: CGFloat
    /// Where the first of the three big rows rests, and how high a row is.
    var rowsTop: CGFloat
    var rowHeight: CGFloat = 34
    /// The middle of the docked picture, from the left edge.
    var dockX: CGFloat = 47
    /// The scroll distance at which the bar starts to appear. `nil` works it out from the rows.
    var barStart: CGFloat?
    /// Keeps a wide, low picture away from the edge of the screen while it drifts left. For tracks on their side on Today.
    var staysOffEdge = false

    struct Placement: Equatable {
        /// The middle of the drawn track, not of its picture.
        var center: CGPoint
        var scale: CGFloat
    }

    struct Bar: Equatable {
        var opacity: CGFloat
        var scale: CGFloat
        var offsetY: CGFloat
        /// Goes from 0 to 1 while the text makes room for the track.
        var room: CGFloat
    }

    /// The middle of the docked track. Its height is the middle of the profile button.
    var dockCenter: CGPoint { CGPoint(x: dockX, y: safeTop + 22) }
    var dockScale: CGFloat { min(50 / trackSize.width, 35 / trackSize.height) }

    /// The track never goes above this until it parks.
    private var ceiling: CGFloat { safeTop + 52 }
    private var floor: CGFloat { timelineTop - 11 }
    /// The scroll distance at which the track is parked.
    var end: CGFloat { max(1, floor - ceiling - 24) }

    /// `y` is how far the page has scrolled from rest. Pulling the page down gives a negative number.
    func track(at y: CGFloat) -> Placement {
        let restY = trackTop + trackSize.height / 2
        let freeRide = max(0, trackTop - ceiling)
        // First it simply moves with the page, also when the page is pulled down.
        guard y > freeRide else { return Placement(center: CGPoint(x: centerX, y: restY - y), scale: 1) }

        // Then the timeline pushes it against the ceiling and it shrinks to fit in between.
        let space = max(0, floor - y - ceiling)
        let squeezed = min(1, space / trackSize.height)
        let middle = min(restY - freeRide, (ceiling + floor - y) / 2)

        // It drifts left early, and only goes up into the bar at the very end.
        let sideways = Self.smooth((y - (end - 217)) / 195)
        let parking = Self.smooth((y - (end - 77)) / 77)
        let scale = max(dockScale, squeezed + (dockScale - squeezed) * parking)
        // A wide, low picture shrinks late. It keeps its distance to the edge of the screen until it parks.
        let edge = min(23, centerX - trackSize.width / 2) * (1 - parking)
        let leftmost = staysOffEdge ? min(centerX, edge + trackSize.width * scale / 2) : 0
        return Placement(
            center: CGPoint(
                x: max(leftmost, centerX + (dockCenter.x - centerX) * sideways),
                y: middle + (dockCenter.y - middle) * parking
            ),
            scale: scale
        )
    }

    /// The small glass bar. It arrives once the third row has faded out.
    func bar(at y: CGFloat) -> Bar {
        let shown = if let barStart {
            Self.smooth((y - barStart) / 40)
        } else {
            Self.smooth((y - (rowsTop + 2 * rowHeight - safeTop - 32)) / 34)
        }
        return Bar(
            opacity: shown,
            scale: 0.94 + 0.06 * shown,
            offsetY: 10 * (1 - shown),
            room: Self.smooth((y - (end - 192)) / 100)
        )
    }

    /// Each big row fades just before it reaches the bar, so two texts never overlap.
    func rowOpacity(_ index: Int, at y: CGFloat) -> CGFloat {
        let top = rowsTop + CGFloat(index) * rowHeight - y
        return min(1, max(0, (top - (safeTop + 22)) / 24))
    }

    private static func smooth(_ value: CGFloat) -> CGFloat {
        let t = min(1, max(0, value))
        return t * t * (3 - 2 * t)
    }
}
