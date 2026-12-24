//
//  ScheduleDayView.swift
//  Staccata
//

import SwiftUI

/// The week strip with the chosen day under it, from midnight to midnight.
struct ScheduleDayView<Switch: View>: View {
    @Binding var day: Date
    @ViewBuilder let viewSwitch: Switch
    @State private var scroll = ScrollPosition(edge: .top)
    @State private var scale = DayScale(hourHeight: savedHourHeight)
    @State private var pinch: Pinch?
    /// How far a pinch has moved the day. The page takes this over as its scroll position afterwards.
    @State private var pinchShift: CGFloat = 0
    /// The page keeps its height during a pinch, so it cannot scroll by itself.
    @State private var heldHeight: CGFloat?
    @State private var view = Viewport()
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Blocks are as tall as their time, so the largest text gets cards instead. Today keeps its now line.
    private var showsCards: Bool { typeSize.isAccessibilitySize && !isToday }

    var body: some View {
        let entries = app.entries(on: day)
        ScrollView {
            Group {
                if showsCards {
                    VStack(spacing: 10) {
                        ForEach(entries) { SessionCard(entry: $0) }
                    }
                    .padding(.horizontal, Theme.margin)
                    .padding(.top, 10)
                    .frame(maxWidth: .infinity, minHeight: 400, alignment: .top)
                    .contentShape(Rectangle())
                    .gesture(HorizontalPan(onEnd: { distance in
                        if abs(distance) > 60 { move(distance < 0 ? 1 : -1) }
                    }))
                } else {
                    DayTimeline(
                        day: day, now: app.now, scale: scale, isPinching: pinch != nil,
                        onSwipe: { newDay in
                            view.swipedTo = newDay
                            day = newDay
                        },
                        onSettle: showSessionsIfHidden
                    )
                    .offset(y: pinchShift)
                    .frame(height: heldHeight ?? scale.height, alignment: .top)
                    .contentShape(Rectangle())
                    .gesture(VerticalPinch(onStart: startPinch, onChange: updatePinch, onEnd: endPinch))
                    .accessibilityZoomAction { action in
                        let middle = view.place.height / 2
                        let hour = scale.hour(atY: view.place.top + middle - PageHeader.drop)
                        heldHeight = scale.height
                        stretch(to: scale.hourHeight * (action.direction == .zoomIn ? 1.4 : 1 / 1.4), keeping: hour, at: middle)
                        settle()
                    }
                }
            }
            // The week rests a little lower while the page is at its top.
            .padding(.top, PageHeader.drop)
            .padding(.bottom, bottomSpace)
            .pageBackground()
        }
        .scrollPosition($scroll)
        // Two fingers would also scroll the page.
        .scrollDisabled(pinch != nil)
        .onScrollGeometryChange(for: Viewport.Place.self) { geometry in
            Viewport.Place(
                top: geometry.contentOffset.y + geometry.contentInsets.top,
                // Already without the bars.
                height: geometry.containerSize.height
            )
        } action: { _, place in
            view.place = place
        }
        .overlay {
            if hasNoSessions {
                Text("No sessions")
                    .font(.body.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(Color(.appBackground), in: .capsule)
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: hasNoSessions)
        .accessibilityAction(named: "Next day") { move(1) }
        .accessibilityAction(named: "Previous day") { move(-1) }
        .tabBarExpandsAtTop()
        .pageHeader(RaceTime.month(day)) { viewSwitch } pinned: { WeekStrip(day: $day) }
        .onChange(of: day, initial: true) {
            // Swiping keeps the time of day that is on screen.
            if view.swipedTo == day { view.swipedTo = nil } else { scroll.scrollTo(y: restingPlace) }
        }
    }

    private var isToday: Bool { RaceTime.isSameDay(day, app.now) }

    /// Keeps the last midnight clear of the live bar.
    private var bottomSpace: CGFloat { app.showsLiveBar ? 24 + Self.liveBarHeight : 24 }
    private static var liveBarHeight: CGFloat { 56 }

    private var hasNoSessions: Bool { app.timelineBlocks(on: day, scale: scale).isEmpty }

    private func move(_ days: Int) { day = RaceTime.adding(days: days, to: day) }

    // MARK: Scrolling

    /// Today opens at the current time, other days at their first session.
    private var restingPlace: CGFloat {
        if showsCards { return 0 }
        if isToday { return max(0, scale.y(RaceTime.hour(of: app.now, on: day)) - 240) }
        let first = app.timelineBlocks(on: day, scale: scale).map { scale.span(of: $0, on: day).lowerBound }.min()
        return max(0, (first ?? scale.y(8)) - 30)
    }

    /// After a swipe, all sessions of the new day can be above or below the screen.
    private func showSessionsIfHidden() {
        let spans = app.timelineBlocks(on: day, scale: scale).map { scale.span(of: $0, on: day) }
        let top = view.place.top, bottom = top + view.place.height
        guard !spans.isEmpty, !spans.contains(where: { $0.upperBound > top + 30 && $0.lowerBound < bottom - 30 }) else { return }
        withAnimation(.smooth(duration: 0.45)) { scroll.scrollTo(y: restingPlace) }
    }

    // MARK: Pinching

    /// What was between the fingers when the pinch began.
    private struct Pinch {
        let hourHeight: CGFloat
        let hour: Double
        /// How far below the top of the page it was, and where the fingers were.
        let distance: CGFloat
        let screenY: CGFloat
        /// How far the page was scrolled past what `lowestTop` allows.
        let extra: CGFloat
    }

    /// Kept for the next time the app opens.
    private static var savedHourHeight: CGFloat {
        get {
            let saved = UserDefaults.standard.double(forKey: "schedule.hourHeight")
            return DayScale.range.contains(saved) ? saved : DayScale.standard
        }
        set { UserDefaults.standard.set(Double(newValue), forKey: "schedule.hourHeight") }
    }

    private func startPinch(_ touch: VerticalPinch.Touch) {
        // A new pinch can begin before the last one has settled.
        if pinchShift != 0 { scrollInsteadOfShift(to: view.place.top - pinchShift) }
        heldHeight = scale.height
        pinch = Pinch(
            hourHeight: scale.hourHeight,
            hour: scale.hour(atY: touch.localY),
            distance: touch.localY + PageHeader.drop - view.place.top,
            screenY: touch.screenY,
            extra: max(0, view.place.top - lowestTop)
        )
    }

    private func updatePinch(_ touch: VerticalPinch.Touch) {
        guard let pinch else { return }
        stretch(to: pinch.hourHeight * touch.scale, keeping: pinch.hour, at: pinch.distance + touch.screenY - pinch.screenY)
    }

    private func endPinch() {
        pinch = nil
        settle()
    }

    /// Stretches the day around one time, which stays at the same place on the screen.
    private func stretch(to hourHeight: CGFloat, keeping hour: Double, at distance: CGFloat) {
        scale.hourHeight = min(max(hourHeight, DayScale.range.lowerBound), DayScale.range.upperBound)
        let top = min(max(0, scale.y(hour) + PageHeader.drop - distance), lowestTop + (pinch?.extra ?? 0))
        pinchShift = view.place.top - top
    }

    /// How far down the page can surely scroll. The end depends on the size of the tab bar, so this leaves out
    /// the height of the live bar. Going further would snap back when the pinch ends.
    private var lowestTop: CGFloat {
        let slack = app.showsLiveBar ? Self.liveBarHeight : 0
        return max(0, scale.height + PageHeader.drop + bottomSpace - view.place.height - slack)
    }

    /// Turns the shift of a pinch into scrolling, which looks the same.
    private func settle() {
        Self.savedHourHeight = scale.hourHeight
        let top = view.place.top - pinchShift
        let grows = scale.height >= heldHeight ?? 0
        // A longer day needs its height before the page can scroll that far. A shorter one keeps its old
        // height until the page has scrolled, or the page would be pushed up.
        if grows { heldHeight = nil } else { scrollInsteadOfShift(to: top) }
        Task {
            try? await Task.sleep(for: .seconds(0.05))
            guard pinch == nil else { return }
            if grows { scrollInsteadOfShift(to: top) } else { heldHeight = nil }
        }
    }

    private func scrollInsteadOfShift(to top: CGFloat) {
        pinchShift = 0
        scroll.scrollTo(y: top)
    }
}

/// What the page shows right now. Not observed, because it changes with every step of a scroll.
private final class Viewport {
    struct Place: Equatable {
        var top: CGFloat = 0
        var height: CGFloat = 600
    }

    var place = Place()
    /// The day that is coming in with a swipe.
    var swipedTo: Date?
}

// MARK: - Week strip

private struct WeekStrip: View {
    @Binding var day: Date
    @State private var shownWeek: Date?
    @Environment(AppModel.self) private var app

    /// The season, one page per week.
    private var weeks: [Date] {
        let days = app.library.weekends.flatMap { [$0.firstDay, $0.lastDay] } + [app.now, day]
        guard let first = days.min(), let last = days.max() else { return [] }
        let start = RaceTime.startOfWeek(first)
        let count = RaceTime.days(from: start, to: last) / 7 + 1
        return (0..<count).map { RaceTime.adding(days: $0 * 7, to: start) }
    }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(weeks, id: \.self) { week in
                    HStack(spacing: 0) {
                        ForEach(0..<7, id: \.self) { offset in
                            DayButton(date: RaceTime.adding(days: offset, to: week), chosen: $day)
                        }
                    }
                    .padding(.horizontal, 12)
                    .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .scrollPosition(id: $shownWeek)
        .frame(height: 80)
        .onAppear { shownWeek = RaceTime.startOfWeek(day) }
        .onChange(of: day) { _, day in
            let week = RaceTime.startOfWeek(day)
            if shownWeek != week { shownWeek = week }
        }
        .onChange(of: shownWeek) { _, week in
            // Swiping by a week keeps the weekday.
            guard let week, week != RaceTime.startOfWeek(day) else { return }
            day = RaceTime.adding(days: RaceTime.days(from: RaceTime.startOfWeek(day), to: day), to: week)
        }
    }
}

private struct DayButton: View {
    let date: Date
    @Binding var chosen: Date
    @Environment(AppModel.self) private var app

    private var isChosen: Bool { RaceTime.isSameDay(date, chosen) }

    var body: some View {
        Button {
            chosen = date
        } label: {
            VStack(spacing: 0) {
                Text(RaceTime.shortWeekday(date))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
                    .frame(height: 16)
                Text("\(RaceTime.dayNumber(date))")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isChosen ? Color(.appBackground) : Color(.ink))
                    .frame(width: 38, height: 38)
                    .background(isChosen ? Color(.ink) : .clear, in: .circle)
                    .padding(.top, 3)
                HStack(spacing: 3) {
                    ForEach(app.series(on: date)) { SeriesMark(series: $0, size: 8) }
                }
                .frame(height: 8)
                .padding(.top, 4)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Seven columns leave no room for larger numbers.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityLabel(app.spokenDay(date))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

// MARK: - Session card

private struct SessionCard: View {
    let entry: SessionEntry
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button {
            app.open(entry, from: track)
        } label: {
            HStack(spacing: 0) {
                CircuitPicture(name: entry.weekend.circuitImage, series: entry.weekend.series, width: 76, trackKey: track)
                    .padding(.trailing, 12)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.weekend.title)
                        .font(.headline)
                        .foregroundStyle(Color(.ink))
                    Text(entry.label)
                        .font(.subheadline)
                        .foregroundStyle(Color(.inkSecondary))
                    if typeSize.isAccessibilitySize { time }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                if !typeSize.isAccessibilitySize { time }
            }
            .padding(.leading, 12)
            .padding(.trailing, 18)
            .padding(.vertical, 8)
            .frame(minHeight: 79)
            .cardBackground(radius: 28)
        }
        .buttonStyle(.pressable)
        .accessibilityLabel("\(entry.weekend.title), \(entry.label), \(RaceTime.time(entry.time))")
    }

    private var track: String? { entry.weekend.trackKey(in: "day-\(entry.id)") }

    private var time: some View {
        Text(RaceTime.time(entry.time))
            .font(.body.weight(.medium))
            .monospacedDigit()
            .foregroundStyle(Color(.ink))
            .fixedSize()
    }
}
