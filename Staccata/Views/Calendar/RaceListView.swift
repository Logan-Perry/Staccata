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
    @Bindable var viewModel: CalendarViewModel
    /// True while a downward drag on the list is moving the sheet instead of scrolling.
    let isScrollDisabled: Bool
    let bottomInset: CGFloat

    /// The race day pinned to the top of the list. `nil` when the selected date is past the month's last race.
    @State private var anchorDay: Date?
    /// Days before this are hidden. While sliding down to a later day it waits until the slide ends,
    /// so the days above stay visible as they move out of view.
    @State private var hiddenBefore: Date = .distantPast
    /// Height of each day section, measured from layout. Heights (unlike positions) don't change
    /// when the content slides, so measuring them can't feed back into the slide.
    @State private var sectionHeights: [Date: CGFloat] = [:]

    private static let slideAnimation: Animation = .smooth(duration: 0.4)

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
        .scrollPosition($viewModel.listScrollPosition)
        .onScrollGeometryChange(for: ListScrollMetrics.self) { geometry in
            let offset = geometry.contentOffset.y + geometry.contentInsets.top
            let maxOffset = geometry.contentSize.height + geometry.contentInsets.top
                + geometry.contentInsets.bottom - geometry.containerSize.height
            return ListScrollMetrics(offset: offset, maxOffset: max(maxOffset, 0))
        } action: { _, metrics in
            viewModel.isListAtTop = metrics.offset <= 1
            viewModel.listContentOffset = metrics.offset
            viewModel.listMaxContentOffset = metrics.maxOffset
        }
        .onChange(of: viewModel.scrollRequest) { _, request in
            show(request)
        }
        .onAppear {
            var request = viewModel.scrollRequest
            request.animated = false
            show(request)
        }
    }

    @ViewBuilder
    private var content: some View {
        if let message = viewModel.loadErrorMessage {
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
        // One container renders all the glass day cards together instead of one pass per card.
        // Spacing 0 keeps separate cards from blending into each other.
        GlassEffectContainer(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(viewModel.listDays, id: \.self) { day in
                    RaceDaySection(
                        day: day,
                        sessions: viewModel.sessions(on: day),
                        onSelectSession: { viewModel.onSelectSession($0) }
                    )
                    .opacity(day < hiddenBefore ? 0 : 1)
                    .allowsHitTesting(day >= hiddenBefore)
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.height
                    } action: { height in
                        sectionHeights[day] = height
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
        let target = request.day
        let hideBefore = target ?? .distantFuture

        guard request.animated else {
            withoutAnimation {
                anchorDay = target
                hiddenBefore = hideBefore
                viewModel.listScrollPosition.scrollTo(y: 0)
            }
            return
        }

        // Going back to an earlier day: show the days in between first, so they slide in.
        if hideBefore < hiddenBefore {
            withoutAnimation { hiddenBefore = hideBefore }
        }
        // The slide and any hand-scrolled offset animate together on the same curve, so the
        // list moves in one continuous motion from wherever it is now.
        withAnimation(Self.slideAnimation) {
            anchorDay = target
            viewModel.listScrollPosition.scrollTo(y: 0)
        } completion: {
            // A newer tap has taken over.
            guard request.id == viewModel.scrollRequest.id else { return }
            // Going forward: hide the days that just slid out above.
            hiddenBefore = hideBefore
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
