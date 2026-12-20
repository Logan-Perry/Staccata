//
//  CalendarViewModel.swift
//  Staccata
//

import SwiftUI
import Observation

/// Where the race list sheet rests. The raw value is the sheet progress at that position.
enum CalendarSheetPosition: Int, CaseIterable {
    case fullscreen, dots, pills, detail

    var progress: CGFloat { CGFloat(rawValue) }
}

enum CalendarToolbarAction {
    case profile
}

/// One cell in the month grid, precomputed so the grid does no date math while animating.
struct CalendarDay: Identifiable {
    let date: Date
    let dayNumber: Int
    let isInDisplayedMonth: Bool
    let isToday: Bool
    let sessions: [RaceSession]
    let accessibilityText: String

    var id: Date { date }
}

/// The weeks shown for one month, including leading and trailing days from neighboring months.
struct MonthLayout {
    let month: Date
    let days: [CalendarDay]

    var rowCount: Int { days.count / 7 }

    func week(_ row: Int) -> ArraySlice<CalendarDay> {
        days[(row * 7)..<(row * 7 + 7)]
    }
}

/// Asks the race list to scroll to a vertical offset.
struct ListOffsetCommand: Equatable {
    var y: CGFloat
    var animated: Bool
    var id: Int
}

/// Asks the race list to scroll so `day`'s header is at the top.
struct ListScrollRequest: Equatable {
    var day: Date?
    var animated: Bool
    var id: Int
}

@Observable
final class CalendarViewModel {
    /// Gregorian, Eastern time, weeks starting on Sunday.
    let calendar: Calendar
    let today: Date
    let weekdaySymbols: [String]

    /// The month in the title and the grid.
    private(set) var displayedMonth: Date
    private(set) var selectedDate: Date

    /// Continuous sheet position: 0 = fullscreen, 1 = dots, 2 = pills, 3 = detail.
    /// It's the single source of truth for the sheet and calendar layout.
    var sheetProgress: CGFloat

    /// The snap position closest to the current progress.
    var sheetPosition: CalendarSheetPosition {
        let index = Int(sheetProgress.rounded())
        return CalendarSheetPosition(rawValue: min(max(index, 0), CalendarSheetPosition.detail.rawValue)) ?? .dots
    }

    /// Sessions grouped by the start of their day in Eastern time. Built once after loading.
    private(set) var sessionsByDay: [Date: [RaceSession]] = [:]
    private(set) var monthLayout: MonthLayout
    private(set) var previousMonthLayout: MonthLayout
    private(set) var nextMonthLayout: MonthLayout
    /// Days in the displayed month that have sessions, in order. The race list lays all of them out,
    /// but only shows them from the selected date on (see `RaceListView`).
    private(set) var listDays: [Date] = []
    private(set) var scrollRequest = ListScrollRequest(day: nil, animated: false, id: 0)
    /// Increments on date taps and month changes, to drive the selection haptic.
    private(set) var selectionFeedbackCount = 0
    private(set) var loadErrorMessage: String?
    /// True until the first load finishes, so the list shows progress instead of "No races".
    private(set) var isLoading = true

    /// Whether the month/year picker is showing under the header.
    private(set) var isMonthPickerPresented = false
    /// Years offered by the month picker: ten either side of today's year.
    var pickerYears: ClosedRange<Int> {
        let year = calendar.component(.year, from: today)
        return (year - 10)...(year + 10)
    }

    /// Whether the race list is scrolled to its top. Only read from gesture handlers.
    @ObservationIgnored var isListAtTop = true
    /// The race list's current and largest vertical scroll offsets. Only read from gesture handlers.
    @ObservationIgnored var listContentOffset: CGFloat = 0
    @ObservationIgnored var listMaxContentOffset: CGFloat = 0
    /// Asks the race list to scroll to an offset. Lets a sheet drag keep going as a list scroll once
    /// the sheet reaches Fullscreen. The list keeps its own scroll position and applies these; storing
    /// the position here instead made SwiftUI update in an endless loop while scrolling.
    private(set) var listOffsetCommand = ListOffsetCommand(y: 0, animated: false, id: 0)

    @ObservationIgnored private let repository: any RaceRepository
    @ObservationIgnored private var hasLoaded = false

    init(dependencies: AppDependencies, initialPosition: CalendarSheetPosition = .dots) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .current
        calendar.timeZone = .eastern
        // Weeks always start on Sunday, whatever the device locale.
        calendar.firstWeekday = 1
        self.calendar = calendar

        let today = calendar.startOfDay(for: dependencies.dateProvider.now)
        self.today = today

        let symbols = calendar.shortWeekdaySymbols
        let shift = calendar.firstWeekday - 1
        weekdaySymbols = (symbols[shift...] + symbols[..<shift]).map { $0.uppercased() }

        let month = calendar.dateInterval(of: .month, for: today)?.start ?? today
        displayedMonth = month
        selectedDate = today
        sheetProgress = initialPosition.progress
        repository = dependencies.raceRepository

        let empty = MonthLayout(month: month, days: [])
        monthLayout = empty
        previousMonthLayout = empty
        nextMonthLayout = empty
        rebuildMonth()
    }

    // MARK: Loading

    func load() async {
        guard !hasLoaded else { return }
        hasLoaded = true

        // Load the whole year once. Month changes then only regroup in-memory data.
        let interval = calendar.dateInterval(of: .year, for: today)
            ?? DateInterval(start: displayedMonth, duration: 366 * 24 * 60 * 60)
        do {
            let sessions = try await repository.sessions(in: interval)
            let calendar = calendar
            sessionsByDay = Dictionary(grouping: sessions) { calendar.startOfDay(for: $0.start) }
            loadErrorMessage = nil
        } catch {
            hasLoaded = false
            loadErrorMessage = "Couldn't load the race schedule."
        }
        isLoading = false
        rebuildMonth()
        requestScroll(to: selectedDate, animated: false)
    }

    // MARK: Derived values

    var monthTitle: String {
        let isCurrentYear = calendar.isDate(displayedMonth, equalTo: today, toGranularity: .year)
        let formatter = isCurrentYear ? CalendarFormatters.monthName : CalendarFormatters.monthAndYear
        return formatter.string(from: displayedMonth)
    }

    func sessions(on day: Date) -> [RaceSession] {
        sessionsByDay[day] ?? []
    }

    func isInDisplayedMonth(_ date: Date) -> Bool {
        calendar.isDate(date, equalTo: displayedMonth, toGranularity: .month)
    }

    /// -1 if `date` is before the displayed month, 1 if after, 0 if inside it.
    func pageOffset(to date: Date) -> Int {
        if isInDisplayedMonth(date) { return 0 }
        return date < displayedMonth ? -1 : 1
    }

    // MARK: Actions

    /// Selects a day in the displayed month and scrolls the list to it.
    func select(_ date: Date) {
        let day = calendar.startOfDay(for: date)
        guard isInDisplayedMonth(day) else { return }
        if day != selectedDate {
            selectedDate = day
            selectionFeedbackCount += 1
        }
        requestScroll(to: day, animated: true)
    }

    /// Moves to the previous (-1) or next (1) month.
    /// Selects `requestedDate` if given, otherwise today (if in that month), otherwise the 1st.
    func showAdjacentMonth(_ offset: Int, selecting requestedDate: Date? = nil) {
        guard let target = calendar.date(byAdding: .month, value: offset, to: displayedMonth) else { return }
        changeMonth(to: target, selecting: requestedDate, playsHaptic: true)
    }

    /// Jumps straight to the month containing `date` (used by the month picker).
    /// No haptic here: the picker wheel already ticks as it turns.
    func showMonth(containing date: Date) {
        guard let target = calendar.dateInterval(of: .month, for: date)?.start, target != displayedMonth else { return }
        changeMonth(to: target, selecting: nil, playsHaptic: false)
    }

    /// Selects `requestedDate` if given, otherwise keeps the selection if it's in the new month,
    /// otherwise today (if in that month), otherwise the 1st.
    private func changeMonth(to target: Date, selecting requestedDate: Date?, playsHaptic: Bool) {
        displayedMonth = target

        if let requestedDate, isInDisplayedMonth(requestedDate) {
            selectedDate = calendar.startOfDay(for: requestedDate)
        } else if isInDisplayedMonth(selectedDate) {
            // Keep the current selection.
        } else if isInDisplayedMonth(today) {
            selectedDate = today
        } else {
            selectedDate = target
        }

        rebuildMonth()
        if playsHaptic {
            selectionFeedbackCount += 1
        }
        requestScroll(to: selectedDate, animated: false)
    }

    /// Opens or closes the month/year picker.
    func onMonthTitleTapped() {
        isMonthPickerPresented.toggle()
    }

    func dismissMonthPicker() {
        isMonthPickerPresented = false
    }

    /// Scrolls the race list to a vertical offset (see `listOffsetCommand`).
    func scrollList(toY y: CGFloat, animated: Bool = false) {
        listOffsetCommand = ListOffsetCommand(y: y, animated: animated, id: listOffsetCommand.id + 1)
    }

    func handleToolbarAction(_ action: CalendarToolbarAction) {
        switch action {
        case .profile:
            break // TODO: Show the profile.
        }
    }

    func onSelectSession(_ session: RaceSession) {
        // TODO: navigate to race detail
        // (Append `session` to a NavigationPath and add `.navigationDestination(for: RaceSession.self)` in CalendarScreen.)
    }

    // MARK: Private

    /// Scrolls to `day`, or to the next day with sessions if it has none.
    private func requestScroll(to day: Date, animated: Bool) {
        let target = listDays.first { $0 >= day }
        scrollRequest = ListScrollRequest(day: target, animated: animated, id: scrollRequest.id + 1)
    }

    /// Rebuilds the grid layouts (current and both neighbors, for paging) and the race list days.
    private func rebuildMonth() {
        monthLayout = makeLayout(for: displayedMonth)
        if let previous = calendar.date(byAdding: .month, value: -1, to: displayedMonth) {
            previousMonthLayout = makeLayout(for: previous)
        }
        if let next = calendar.date(byAdding: .month, value: 1, to: displayedMonth) {
            nextMonthLayout = makeLayout(for: next)
        }
        listDays = sessionsByDay.keys.filter { isInDisplayedMonth($0) }.sorted()
    }

    private func makeLayout(for month: Date) -> MonthLayout {
        guard let dayCount = calendar.range(of: .day, in: .month, for: month)?.count else {
            return MonthLayout(month: month, days: [])
        }
        let leadingDays = (calendar.component(.weekday, from: month) - calendar.firstWeekday + 7) % 7
        let rowCount = (leadingDays + dayCount + 6) / 7
        guard let gridStart = calendar.date(byAdding: .day, value: -leadingDays, to: month) else {
            return MonthLayout(month: month, days: [])
        }

        let days = (0..<(rowCount * 7)).compactMap { offset -> CalendarDay? in
            guard let date = calendar.date(byAdding: .day, value: offset, to: gridStart) else { return nil }
            let sessions = sessionsByDay[date] ?? []
            return CalendarDay(
                date: date,
                dayNumber: calendar.component(.day, from: date),
                isInDisplayedMonth: calendar.isDate(date, equalTo: month, toGranularity: .month),
                isToday: date == today,
                sessions: sessions,
                accessibilityText: accessibilityText(for: date, sessionCount: sessions.count)
            )
        }
        return MonthLayout(month: month, days: days)
    }

    /// For example "Sunday, June 21, 2 races".
    private func accessibilityText(for date: Date, sessionCount: Int) -> String {
        let day = CalendarFormatters.fullDay.string(from: date)
        switch sessionCount {
        case 0: return day
        case 1: return "\(day), 1 race"
        default: return "\(day), \(sessionCount) races"
        }
    }
}
