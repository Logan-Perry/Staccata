//
//  CalendarMetrics.swift
//  Staccata
//

import SwiftUI

/// Every layout constant for the Calendar tab, in one place for tuning.
struct CalendarMetrics {
    // MARK: Header
    static let headerHeight: CGFloat = 60
    static let headerHorizontalPadding: CGFloat = 20
    /// The up/down chevron next to the month title.
    static let titleChevronWidth: CGFloat = 10
    /// Height of each chevron (from its tip to the ends of its arms).
    static let titleChevronArmHeight: CGFloat = 4.5
    /// Space between the two chevrons. Raise it to spread them apart.
    static let titleChevronGap: CGFloat = 8
    static let titleChevronLineWidth: CGFloat = 1.2

    // MARK: Month picker
    static let monthPickerCornerRadius: CGFloat = 36
    static let monthPickerHorizontalInset: CGFloat = 12
    static let monthPickerTopInset: CGFloat = 4
    static let monthPickerYearWidth: CGFloat = 130
    /// Dims the screen behind the picker. Tapping it closes the picker.
    static let monthPickerScrimOpacity: Double = 0.2
    /// Opening has a little bounce; closing is quicker and settles without overshoot.
    static let monthPickerOpenAnimation: Animation = .spring(response: 0.45, dampingFraction: 0.72)
    static let monthPickerCloseAnimation: Animation = .spring(response: 0.3, dampingFraction: 0.9)
    /// Where the panel grows from: roughly the month title, near the panel's top-left.
    static let monthPickerAnchor = UnitPoint(x: 0.2, y: 0.05)
    /// The panel's size at the start of opening (and end of closing).
    static let monthPickerCollapsedScale: CGFloat = 0.3
    /// Used instead of the springs above when Reduce Motion is on.
    static let reducedMotionFade: Animation = .easeInOut(duration: 0.2)

    // MARK: Grid
    static let weekdayRowHeight: CGFloat = 34
    /// Space between the screen edge and the grid. Cards inherit this, so keep it at 12 or more.
    static let gridHorizontalPadding: CGFloat = 12
    /// Space between the last grid row and the sheet's top edge.
    static let gridBottomPadding: CGFloat = 6

    // MARK: Row heights per sheet position
    static let collapsedRowHeight: CGFloat = 24
    static let dotsRowHeight: CGFloat = 52
    static let pillsRowHeight: CGFloat = 68
    /// Preferred Detail row height. Shrinks on short screens or 6-row months so the sheet still peeks.
    static let detailRowHeight: CGFloat = 112

    // MARK: Sheet snap positions
    /// Gap between the header and the sheet in Fullscreen.
    static let fullscreenSheetGap: CGFloat = 8
    /// How much of the sheet stays visible in Detail (the grabber plus the first day header).
    static let detailMinimumPeek: CGFloat = 76

    // MARK: Day cell
    /// Largest Dynamic Type size the month grid follows. Its rows have fixed heights that the sheet
    /// positions depend on, so text beyond this would overflow the cells.
    static let gridMaxDynamicTypeSize: DynamicTypeSize = .xxLarge
    static let selectionCircleDiameter: CGFloat = 36
    /// Distance from the top of a cell to its first indicator.
    static let indicatorTop: CGFloat = 40
    /// Opacity of indicators on days outside the displayed month.
    static let outsideMonthIndicatorOpacity: Double = 0.4
    /// The same, when the user has Increase Contrast turned on.
    static let outsideMonthIndicatorOpacityIncreasedContrast: Double = 0.65

    // MARK: Dots
    static let maxDots = 3
    static let dotDiameter: CGFloat = 6
    /// Distance between dot centers. Less than the diameter, so dots overlap slightly.
    static let dotSpacing: CGFloat = 4.75
    /// Width of the see-through outline each dot cuts into the one beneath it where they overlap.
    static let dotKnockoutWidth: CGFloat = 0.8

    // MARK: Pills
    static let maxPills = 2
    static let pillHeight: CGFloat = 5.5
    static let pillSpacing: CGFloat = 2.5
    /// Pill width as a fraction of the cell width.
    static let pillWidthFraction: CGFloat = 0.56

    // MARK: Cards
    static let maxCards = 2
    static let cardHeight: CGFloat = 28
    static let cardSpacing: CGFloat = 2
    static let cardCornerRadius: CGFloat = 5
    /// Space between a card and its cell's edges.
    static let cardHorizontalInset: CGFloat = 2
    static let cardBottomPadding: CGFloat = 4
    static let cardTitleFontSize: CGFloat = 10
    static let cardTimeFontSize: CGFloat = 9.5

    // MARK: Sheet
    static let sheetCornerRadius: CGFloat = 34
    static let grabberAreaHeight: CGFloat = 22
    /// Height of the band at the top of the sheet that drags it, across the full width.
    /// Covers the grabber and the first day's title.
    static let sheetDragBandHeight: CGFloat = 64
    static let grabberSize = CGSize(width: 36, height: 5)
    /// Releases faster than this (points per second) count as a flick and move at least one position.
    /// Raise it to make the sheet harder to flick; lower it to make flicks easier.
    static let flickVelocity: CGFloat = 1100
    /// A flick must also have moved the sheet at least this far, so quick small touches don't change position.
    static let flickMinimumDistance: CGFloat = 24
    /// Leaving Fullscreen is easier than the other moves.
    /// Pulling the sheet down at least this far from Fullscreen drops it to Dots on release.
    static let fullscreenReleaseDistance: CGFloat = 60
    /// A downward flick from Fullscreen faster than this (points per second) drops it to Dots.
    static let fullscreenFlickVelocity: CGFloat = 400
    /// How far (in seconds of the release velocity) momentum carries the sheet before picking the nearest position.
    /// Smaller = less sensitive. iOS's own projection is roughly 0.2–0.3 s, which overshoots on short gaps like Dots ↔ Pills.
    static let snapProjectionTime: CGFloat = 0.08

    // MARK: Gestures and animation
    /// Movement needed before a drag on the grid picks its axis.
    static let axisLockDistance: CGFloat = 10
    /// Fraction of the screen width a (projected) swipe must cover to change months.
    static let monthSwipeThreshold: CGFloat = 0.3
    static let snapAnimation: Animation = .spring(response: 0.35, dampingFraction: 0.85)
    static let pageAnimation: Animation = .spring(response: 0.35, dampingFraction: 0.9)
    static let selectionAnimation: Animation = .spring(response: 0.3, dampingFraction: 0.75)

    // MARK: Race list
    static let listHorizontalPadding: CGFloat = 16
    /// Space above each day header. Also keeps the previous day's card (and its shadow)
    /// at or above the sheet's top edge when the list is scrolled to a day.
    static let daySectionTopSpacing: CGFloat = 34
    static let dayCardCornerRadius: CGFloat = 28
}

/// Colors used by the calendar.
enum CalendarStyle {
    /// The app's red accent (matches the `AccentColor` asset, system red).
    static let accent = Color.red

    /// The race list sheet's background.
    static let sheetBackground = Color(.secondarySystemGroupedBackground)

    /// The accent color for a series. Every series uses the app red for now.
    static func color(for series: String) -> Color {
        accent
    }
}

/// Shared date formatters. All of them show US Eastern time.
enum CalendarFormatters {
    static let weekday = make(template: "EEEE")
    static let monthDay = make(template: "MMMMd")
    static let fullDay = make(template: "EEEEMMMMd")
    static let monthName = make(template: "LLLL")
    static let monthAndYear = make(template: "LLLLyyyy")
    static let clockTime = make(format: "h:mm")
    static let meridiem = make(format: "a")
    static let hourOnly = make(format: "h a")
    static let hourAndMinute = make(format: "h:mm a")

    static let spokenTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeZone = .eastern
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()

    /// "9 AM" on the hour, otherwise "10:30 AM".
    static func compactTime(_ date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .eastern
        let minute = calendar.component(.minute, from: date)
        return (minute == 0 ? hourOnly : hourAndMinute).string(from: date)
    }

    /// The real abbreviation for the date, such as "EDT" in summer and "EST" in winter.
    static func zoneAbbreviation(for date: Date) -> String {
        TimeZone.eastern.abbreviation(for: date) ?? "ET"
    }

    private static func make(template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.timeZone = .eastern
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }

    private static func make(format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.timeZone = .eastern
        formatter.dateFormat = format
        return formatter
    }
}
