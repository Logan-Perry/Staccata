//
//  MonthYearPickerView.swift
//  Staccata
//

import SwiftUI

/// Month and year wheels shown in a rounded panel under the header when the month title is tapped.
/// Turning either wheel jumps the calendar to that month right away.
struct MonthYearPickerView: View {
    let calendar: Calendar
    let displayedMonth: Date
    let years: ClosedRange<Int>
    let onSelectMonth: (Date) -> Void

    private var month: Int { calendar.component(.month, from: displayedMonth) }
    private var year: Int { calendar.component(.year, from: displayedMonth) }

    var body: some View {
        HStack(spacing: 0) {
            Picker("Month", selection: monthBinding) {
                ForEach(1...12, id: \.self) { month in
                    Text(calendar.standaloneMonthSymbols[month - 1])
                        .tag(month)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxWidth: .infinity)

            Picker("Year", selection: yearBinding) {
                ForEach(years, id: \.self) { year in
                    // Verbatim so years aren't formatted as "2,026".
                    Text(verbatim: "\(year)")
                        .tag(year)
                }
            }
            .pickerStyle(.wheel)
            .frame(width: CalendarMetrics.monthPickerYearWidth)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: CalendarMetrics.monthPickerCornerRadius, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: .black.opacity(0.18), radius: 24, y: 8)
        }
    }

    private var monthBinding: Binding<Int> {
        Binding(
            get: { month },
            set: { select(month: $0, year: year) }
        )
    }

    private var yearBinding: Binding<Int> {
        Binding(
            get: { year },
            set: { select(month: month, year: $0) }
        )
    }

    private func select(month: Int, year: Int) {
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: 1)) else { return }
        onSelectMonth(date)
    }
}

/// The month picker grows out of the month title: it starts small and transparent near the
/// panel's top-left (where the title is) and springs to full size.
/// (No blur: blurring the wheel pickers every frame made the animation stutter on older iPhones.)
struct MonthPickerTransition: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .scaleEffect(
                phase.isIdentity ? 1 : CalendarMetrics.monthPickerCollapsedScale,
                anchor: CalendarMetrics.monthPickerAnchor
            )
            .opacity(phase.isIdentity ? 1 : 0)
    }
}

#Preview("Month picker", traits: .sizeThatFitsLayout) {
    let model = CalendarViewModel(dependencies: .live)
    MonthYearPickerView(
        calendar: model.calendar,
        displayedMonth: model.displayedMonth,
        years: model.pickerYears,
        onSelectMonth: { _ in }
    )
    .padding()
}
