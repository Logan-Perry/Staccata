//
//  DayCellView.swift
//  Staccata
//

import SwiftUI

/// One date in the month grid: the number, the selection circle and the event indicators.
struct DayCellView: View {
    private typealias M = CalendarMetrics

    let day: CalendarDay
    let isSelected: Bool
    let progress: CGFloat
    let width: CGFloat
    let height: CGFloat
    let cardCapacity: Int
    /// Shared by all cells so the selection circle glides between dates. `nil` for neighboring-month grids.
    let selectionNamespace: Namespace.ID?
    let onSelect: (Date) -> Void

    var body: some View {
        Button {
            onSelect(day.date)
        } label: {
            ZStack(alignment: .top) {
                number
                    .frame(height: M.selectionCircleDiameter)

                if !day.sessions.isEmpty {
                    EventIndicatorView(
                        sessions: day.sessions,
                        progress: progress,
                        cellWidth: width,
                        cardCapacity: cardCapacity,
                        isDimmed: !day.isInDisplayedMonth
                    )
                    .padding(.top, M.indicatorTop)
                }
            }
            .frame(width: width, height: height, alignment: .top)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.accessibilityText)
        .accessibilityValue(day.isToday ? "Today" : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var number: some View {
        ZStack {
            if isSelected {
                selectionCircle
            }
            Text(day.dayNumber, format: .number)
                .font(.system(size: M.dayNumberFontSize, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(numberColor)
        }
    }

    @ViewBuilder
    private var selectionCircle: some View {
        // Today's selection is red (like Apple Calendar). Other days use the primary color.
        let circle = Circle()
            .fill(day.isToday ? CalendarStyle.accent : Color.primary)
            .frame(width: M.selectionCircleDiameter, height: M.selectionCircleDiameter)
        if let selectionNamespace {
            circle.matchedGeometryEffect(id: "selection", in: selectionNamespace)
        } else {
            circle
        }
    }

    private var numberColor: Color {
        if isSelected {
            return day.isToday ? .white : Color(.systemBackground)
        }
        if day.isToday {
            return CalendarStyle.accent
        }
        return day.isInDisplayedMonth ? .primary : Color(.tertiaryLabel)
    }
}
