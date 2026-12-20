//
//  MonthGridView.swift
//  Staccata
//

import SwiftUI

/// The weeks of one month, 7 columns, with row heights driven by the sheet.
struct MonthGridView: View {
    let layout: MonthLayout
    let selectedDate: Date
    let progress: CGFloat
    let rowHeight: CGFloat
    let cellWidth: CGFloat
    let cardCapacity: Int
    let selectionNamespace: Namespace.ID?
    let onSelect: (Date) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<layout.rowCount, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(layout.week(row)) { day in
                        DayCellView(
                            day: day,
                            isSelected: day.isInDisplayedMonth && day.date == selectedDate,
                            progress: progress,
                            width: cellWidth,
                            height: rowHeight,
                            cardCapacity: cardCapacity,
                            selectionNamespace: selectionNamespace,
                            onSelect: onSelect
                        )
                    }
                }
                .frame(height: rowHeight, alignment: .top)
            }
        }
        .padding(.horizontal, CalendarMetrics.gridHorizontalPadding)
        .dynamicTypeSize(...CalendarMetrics.gridMaxDynamicTypeSize)
    }
}

/// "SUN MON TUE …" over the grid's columns.
struct WeekdayHeaderView: View {
    let symbols: [String]
    let cellWidth: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            ForEach(symbols.indices, id: \.self) { index in
                Text(symbols[index])
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: cellWidth)
            }
        }
        .padding(.horizontal, CalendarMetrics.gridHorizontalPadding)
        .frame(height: CalendarMetrics.weekdayRowHeight)
        .dynamicTypeSize(...CalendarMetrics.gridMaxDynamicTypeSize)
        .accessibilityHidden(true)
    }
}
