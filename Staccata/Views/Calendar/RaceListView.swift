//
//  RaceListView.swift
//  Staccata
//

import SwiftUI

/// The race list inside the sheet, grouped by day. Each day shares one rounded card.
///
/// The list always lays out every race day of the month, but slides its content up so the
/// selected date sits at the top, and hides the days above it. That way it can't be scrolled back
/// past the selected date, and a date tap is one smooth, exactly measured slide in either direction
/// (no adding or removing sections mid-scroll).
struct RaceListView: View {
    let viewModel: CalendarViewModel
    /// True while a downward drag on the list is moving the sheet instead of scrolling.
    let isScrollDisabled: Bool
    let bottomInset: CGFloat

    /// The race day pinned to the top of the list. `nil` when the selected date is past the month's last race.
    @State private var anchorDay: Date?
    /// The list's own scroll position. Kept here, not in the view model (see `listOffsetCommand`).
    @State private var scrollPosition = ScrollPosition()
    /// Days before this aren't drawn (card and shadow), so they can't show when the list bounces
    /// past its top. While sliding forward it stays put until the slide ends, so the days above
    /// stay visible as they move off the top.
    @State private var visibleFrom: Date = .distantPast
    /// Height of each day section, measured from layout. Heights (unlike positions) don't change
    /// when the content slides, so measuring them can't feed back into the slide.
    @State private var sectionHeights: [Date: CGFloat] = [:]

    private static let slideDuration: Double = 0.4
    private static let slideAnimation: Animation = .smooth(duration: slideDuration)

    /// How far the content is slid up so `anchorDay` sits at the top of the list:
    /// the total height of the days before it (or of all days if there's no anchor).
    private var hiddenHeight: CGFloat {
        var height: CGFloat = 0
        for day in viewModel.listDays {
            if let anchorDay, day >= anchorDay { break }
            height += sectionHeights[day] ?? 0
        }
        return height
    }

    var body: some View {
        ScrollView {
            content

            // Room at the end so the last days can still scroll up to the top of the sheet.
            Color.clear
                .containerRelativeFrame(.vertical) { length, _ in length * 0.5 }
        }
        .scrollDisabled(isScrollDisabled)
        .scrollIndicators(.hidden)
        // The sheet's own top edge already separates the list. Without this, the system dims
        // the area under the grabber whenever an earlier day is scrolled above it.
        .scrollEdgeEffectHidden(true, for: .top)
        .contentMargins(.bottom, bottomInset, for: .scrollContent)
        .scrollPosition($scrollPosition)
        .onScrollGeometryChange(for: ListScrollMetrics.self) { geometry in
            let offset = geometry.contentOffset.y + geometry.contentInsets.top
            let maxOffset = geometry.contentSize.height + geometry.contentInsets.top
                + geometry.contentInsets.bottom - geometry.containerSize.height
            // Rounded to whole points so sub-point layout jitter doesn't count as a change.
            return ListScrollMetrics(offset: offset.rounded(), maxOffset: max(maxOffset, 0).rounded())
        } action: { _, metrics in
            viewModel.isListAtTop = metrics.offset <= 1
            viewModel.listContentOffset = metrics.offset
            viewModel.listMaxContentOffset = metrics.maxOffset
        }
        .onChange(of: viewModel.scrollRequest) { _, request in
            show(request)
        }
        .onChange(of: viewModel.listOffsetCommand) { _, command in
            if command.animated {
                // Coasting after a flick.
                withAnimation(.smooth(duration: 0.6)) {
                    scrollPosition.scrollTo(y: command.y)
                }
            } else {
                withoutAnimation { scrollPosition.scrollTo(y: command.y) }
            }
        }
        .onAppear {
            var request = viewModel.scrollRequest
            request.animated = false
            show(request)
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading {
            // Inline, never full-screen, so the calendar stays usable while the schedule loads.
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
                .accessibilityLabel("Loading races")
        } else if let message = viewModel.loadErrorMessage {
            emptyState(message)
        } else if viewModel.listDays.isEmpty {
            emptyState("No races scheduled")
        } else {
            days
                .overlay(alignment: .top) {
                    if anchorDay == nil {
                        emptyState("No more races this month")
                    }
                }
        }
    }

    private var days: some View {
        // Note: no GlassEffectContainer here. Inside one, hidden days still drew, the list took on a
        // darker tint, and the layout could lock up; each card renders its own glass instead.
        VStack(alignment: .leading, spacing: 0) {
            ForEach(viewModel.listDays, id: \.self) { day in
                if day < visibleFrom, let height = sectionHeights[day] {
                    // An earlier day: not drawn at all, just an empty space of its measured height,
                    // so nothing of it (card or shadow) can show when the list bounces.
                    Color.clear
                        .frame(height: height)
                } else {
                    RaceDaySection(
                        day: day,
                        sessions: viewModel.sessions(on: day),
                        onSelectSession: { viewModel.onSelectSession($0) }
                    )
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.height
                    } action: { height in
                        // Only store real changes: re-storing tiny sub-point differences re-runs
                        // layout, which made the list re-measure several times per frame.
                        if abs((sectionHeights[day] ?? -1) - height) > 0.5 {
                            sectionHeights[day] = height
                        }
                    }
                }
            }
        }
        .padding(.horizontal, CalendarMetrics.listHorizontalPadding)
        // Slide the content up so the anchor day is the first thing in the list.
        .padding(.top, -hiddenHeight)
    }

    /// Pins the requested day to the top of the list.
    /// Date taps slide there smoothly from exactly what's on screen; month changes and first load jump.
    private func show(_ request: ListScrollRequest) {
        // With no race left this month, nothing is shown.
        let newVisibleFrom = request.day ?? .distantFuture

        guard request.animated else {
            withoutAnimation {
                anchorDay = request.day
                visibleFrom = newVisibleFrom
                scrollPosition.scrollTo(y: 0)
            }
            return
        }

        // Going back: show the earlier days right away so they slide in.
        if newVisibleFrom < visibleFrom {
            withoutAnimation { visibleFrom = newVisibleFrom }
        }
        // The slide and any hand-scrolled offset animate together on the same curve, so the
        // list moves in one continuous motion from wherever it is now.
        withAnimation(Self.slideAnimation) {
            anchorDay = request.day
            scrollPosition.scrollTo(y: 0)
        }
        // Going forward: once the slide is over, stop drawing the days that moved off the top.
        // A timer (rather than the animation's completion) so this always happens.
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(Self.slideDuration + 0.05))
            guard request.id == viewModel.scrollRequest.id else { return } // A newer tap took over.
            withoutAnimation { visibleFrom = newVisibleFrom }
        }
    }

    private func withoutAnimation(_ changes: () -> Void) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction, changes)
    }

    private func emptyState(_ message: String) -> some View {
        Text(message)
            .font(.headline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
    }
}

private struct ListScrollMetrics: Equatable {
    var offset: CGFloat
    var maxOffset: CGFloat
}

/// "Sunday June 21" followed by one card with that day's sessions.
private struct RaceDaySection: View {
    let day: Date
    let sessions: [RaceSession]
    let onSelectSession: (RaceSession) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            let weekday = Text(CalendarFormatters.weekday.string(from: day)).fontWeight(.semibold)
            let date = Text(CalendarFormatters.monthDay.string(from: day)).foregroundStyle(.secondary)
            Text("\(weekday) \(date)")
                .font(.title2)
                .padding(.horizontal, 16)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                ForEach(sessions) { session in
                    if session.id != sessions.first?.id {
                        Divider()
                            .padding(.horizontal, 16)
                    }
                    // Rows will open a race detail screen later.
                    Button {
                        onSelectSession(session)
                    } label: {
                        RaceRowView(session: session)
                    }
                    .buttonStyle(.plain)
                }
            }
            .glassEffect(.regular, in: .rect(cornerRadius: CalendarMetrics.dayCardCornerRadius))
        }
        .padding(.top, CalendarMetrics.daySectionTopSpacing)
    }
}
