//
//  CalendarSheet.swift
//  Staccata
//

import SwiftUI

// MARK: - Geometry

/// Maps the sheet's continuous progress (0...3) to on-screen positions, and back.
///
/// Positions: 0 = fullscreen, 1 = dots, 2 = pills, 3 = detail. Between them, everything is
/// linearly interpolated, so the grid's bottom edge always meets the sheet's top edge.
struct SheetGeometry {
    private typealias M = CalendarMetrics

    let containerHeight: CGFloat
    let rowCount: Int
    /// Y of the first grid row.
    let gridTop: CGFloat
    /// Detail row height after fitting to the screen.
    let detailRowHeight: CGFloat
    /// Sheet top for each position, indexed by raw value. Always strictly increasing.
    let snapTops: [CGFloat]

    private let rows: CGFloat
    private let gridBase: CGFloat

    init(containerHeight: CGFloat, rowCount: Int) {
        let rows = CGFloat(max(rowCount, 1))
        let gridTop = M.headerHeight + M.weekdayRowHeight
        let gridBase = gridTop + M.gridBottomPadding

        let fullscreen = M.headerHeight + M.fullscreenSheetGap
        let dots = max(gridBase + rows * M.dotsRowHeight, fullscreen + 1)
        let pills = max(gridBase + rows * M.pillsRowHeight, dots + 1)
        // Shrink Detail rows if needed so the grabber and first day header stay visible.
        let fittedRow = (containerHeight - M.detailMinimumPeek - gridBase) / rows
        let detailRow = max(min(M.detailRowHeight, fittedRow), M.pillsRowHeight + 8)
        let detail = max(gridBase + rows * detailRow, pills + 1)

        self.containerHeight = containerHeight
        self.rowCount = rowCount
        self.gridTop = gridTop
        self.rows = rows
        self.gridBase = gridBase
        self.detailRowHeight = (detail - gridBase) / rows
        self.snapTops = [fullscreen, dots, pills, detail]
    }

    /// How many event cards fit under a date in Detail.
    var cardCapacity: Int {
        let available = detailRowHeight - M.indicatorTop - M.cardBottomPadding + M.cardSpacing
        let fitting = Int(available / (M.cardHeight + M.cardSpacing))
        return min(max(fitting, 1), M.maxCards)
    }

    private var lastIndex: Int { snapTops.count - 1 }

    /// The sheet's top edge for a progress value. Extrapolates past the ends (for rubber-banding).
    func top(forProgress progress: CGFloat) -> CGFloat {
        let segment = min(max(Int(progress.rounded(.down)), 0), lastIndex - 1)
        let fraction = progress - CGFloat(segment)
        return snapTops[segment] + (snapTops[segment + 1] - snapTops[segment]) * fraction
    }

    /// The progress value for a sheet top edge. The inverse of `top(forProgress:)`.
    func progress(forTop top: CGFloat) -> CGFloat {
        var segment = 0
        while segment < lastIndex - 1 && top > snapTops[segment + 1] {
            segment += 1
        }
        let start = snapTops[segment]
        let end = snapTops[segment + 1]
        return CGFloat(segment) + (top - start) / (end - start)
    }

    /// Grid row height for a progress value. From Dots down, rows exactly fill the space above the sheet.
    /// Toward Fullscreen they collapse while the sheet covers them.
    func rowHeight(forProgress progress: CGFloat) -> CGFloat {
        let p = min(max(progress, 0), CGFloat(lastIndex))
        if p >= 1 {
            return (top(forProgress: p) - gridBase) / rows
        }
        return M.collapsedRowHeight + (M.dotsRowHeight - M.collapsedRowHeight) * p
    }

    /// Adds resistance when dragging past the first or last position.
    func rubberBanded(_ top: CGFloat) -> CGFloat {
        let minTop = snapTops[0]
        let maxTop = snapTops[lastIndex]
        if top < minTop { return minTop - Self.resistance(minTop - top) }
        if top > maxTop { return maxTop + Self.resistance(top - maxTop) }
        return top
    }

    func nearestPosition(toTop top: CGFloat) -> CalendarSheetPosition {
        CalendarSheetPosition.allCases.min { abs(snapTops[$0.rawValue] - top) < abs(snapTops[$1.rawValue] - top) } ?? .dots
    }

    /// Where a drag should settle. Adds a short momentum projection to the release point,
    /// makes a deliberate flick move at least one step, and never jumps more than one step.
    func snapTarget(currentTop: CGFloat, startTop: CGFloat, velocity: CGFloat) -> CalendarSheetPosition {
        // Leaving Fullscreen: a short pull or a light downward flick is enough to drop to Dots
        // (unless the finger is clearly pushing back up at release).
        let fullscreenTop = snapTops[CalendarSheetPosition.fullscreen.rawValue]
        if abs(startTop - fullscreenTop) < 1, currentTop < snapTops[CalendarSheetPosition.dots.rawValue] {
            let pulled = currentTop - startTop
            let pulledFarEnough = pulled >= M.fullscreenReleaseDistance && velocity > -M.flickVelocity
            let flickedDown = velocity > M.fullscreenFlickVelocity && pulled > 0
            return pulledFarEnough || flickedDown ? .dots : .fullscreen
        }

        let current = nearestPosition(toTop: currentTop)
        let projectedTop = currentTop + velocity * M.snapProjectionTime
        var target = nearestPosition(toTop: projectedTop)
        // A flick only counts if the finger moved a real distance, so small, quick touches stay put.
        let isFlick = abs(velocity) > M.flickVelocity && abs(currentTop - startTop) >= M.flickMinimumDistance
        if target == current, isFlick {
            let step = velocity > 0 ? 1 : -1
            target = CalendarSheetPosition(rawValue: current.rawValue + step) ?? current
        }
        let clamped = min(max(target.rawValue, current.rawValue - 1), current.rawValue + 1)
        return CalendarSheetPosition(rawValue: clamped) ?? current
    }

    /// True if moving from `old` to `new` passes over a snap position (a whole number).
    /// Leaving a position you're resting on doesn't count.
    static func crossesSnapPoint(from old: CGFloat, to new: CGFloat) -> Bool {
        let lower = min(old, new)
        let upper = max(old, new)
        let next = lower.rounded(.down) + 1
        return next < upper && next >= 0 && next <= CGFloat(CalendarSheetPosition.detail.rawValue)
    }

    private static func resistance(_ distance: CGFloat) -> CGFloat {
        let limit: CGFloat = 120
        return limit * (1 - 1 / (distance * 0.55 / limit + 1))
    }
}

/// Bookkeeping for an in-progress sheet drag.
struct SheetDragState {
    var startTop: CGFloat
    /// Translation when the sheet started following the finger, so it doesn't jump.
    var startTranslation: CGFloat
    var lastProgress: CGFloat
    /// The list's scroll offset when the drag began.
    var startListOffset: CGFloat = 0
    /// True once the sheet has reached Fullscreen and the drag is scrolling the list instead.
    var isScrollingList = false
}

// MARK: - Progress reader

/// Re-renders its content on every animation frame with the interpolated progress.
/// This keeps the calendar's dots → pills → cards morph live during snap animations, not only while dragging.
@Animatable
struct SheetProgressReader<Content: View>: View {
    var progress: CGFloat
    @AnimatableIgnored var content: (CGFloat) -> Content

    var body: some View {
        content(progress)
    }
}

// MARK: - Sheet view

/// The rounded sheet holding the race list. Its top edge follows `progress`.
struct CalendarSheet<Content: View>: View {
    private typealias M = CalendarMetrics

    let progress: CGFloat
    let geometry: SheetGeometry
    /// Extra height so the sheet runs under the floating tab bar.
    let bottomOverhang: CGFloat
    let onDragChanged: (DragGesture.Value) -> Void
    let onDragEnded: (DragGesture.Value) -> Void
    let onAccessibilityAdjust: (AccessibilityAdjustmentDirection) -> Void
    @ViewBuilder let content: Content

    private var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: M.sheetCornerRadius,
            topTrailingRadius: M.sheetCornerRadius,
            style: .continuous
        )
    }

    var body: some View {
        let top = geometry.top(forProgress: progress)
        // Always as tall as it is at Fullscreen; lower positions just push the bottom off screen.
        // A fixed size means dragging only moves the sheet: the list isn't re-laid out and the
        // shadow isn't re-rendered on every frame.
        let height = max(0, geometry.containerHeight - geometry.snapTops[0] + bottomOverhang)

        // The list fills the whole sheet and the grabber floats on top, so content is only ever
        // clipped at the sheet's rounded top edge (never along a visible line under the grabber).
        ZStack(alignment: .top) {
            content
            grabber
        }
        .frame(maxWidth: .infinity)
        .frame(height: height, alignment: .top)
        .clipShape(shape)
        .background {
            shape
                .fill(CalendarStyle.sheetBackground)
                .shadow(color: .black.opacity(0.1), radius: 18, y: -2)
        }
        .offset(y: top)
        // When a month needs a different number of rows, glide the sheet to its new spot.
        .animation(M.snapAnimation, value: geometry.rowCount)
    }

    private var grabber: some View {
        Capsule()
            .fill(Color(.tertiaryLabel))
            .frame(width: M.grabberSize.width, height: M.grabberSize.height)
            .frame(height: M.grabberAreaHeight)
            // The draggable area is a taller band across the sheet's full width (not just the
            // grabber pill), so the sheet can be pulled from anywhere along its top.
            .frame(maxWidth: .infinity, minHeight: M.sheetDragBandHeight, alignment: .top)
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .global)
                    .onChanged(onDragChanged)
                    .onEnded(onDragEnded)
            )
            .accessibilityElement()
            .accessibilityLabel("Race list")
            .accessibilityHint("Swipe up or down to resize the calendar")
            .accessibilityAdjustableAction(onAccessibilityAdjust)
    }
}
