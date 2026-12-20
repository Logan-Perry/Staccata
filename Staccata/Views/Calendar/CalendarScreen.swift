//
//  CalendarScreen.swift
//  Staccata
//

import SwiftUI

/// The Calendar tab: month header, a month grid that resizes with the sheet, and the draggable race list sheet.
struct CalendarScreen: View {
    private typealias M = CalendarMetrics

    let viewModel: CalendarViewModel

    @Namespace private var selectionNamespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Sheet drag
    @State private var sheetDrag: SheetDragState?
    @State private var snapCrossingCount = 0
    @State private var settleCount = 0

    // Grid drag (horizontal = change month, vertical = move the sheet)
    @State private var gridDragAxis: Axis?
    @State private var gridDragStartX: CGFloat = 0
    @GestureState private var isGridDragActive = false

    // List drag (pulls the sheet down when the list is at its top)
    @State private var listDragMovesSheet: Bool?
    @GestureState private var isListDragActive = false

    // Month paging
    @State private var pageOffset: CGFloat = 0
    @State private var isPaging = false
    /// A month change whose slide animation is still running. Swapping in the new month waits for it.
    @State private var pendingPage: PendingPage?
    /// Bumped whenever paging starts something new, so completions from older animations are ignored.
    @State private var pageGeneration = 0

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let geometry = SheetGeometry(
                    containerHeight: proxy.size.height,
                    rowCount: viewModel.monthLayout.rowCount
                )
                SheetProgressReader(progress: viewModel.sheetProgress) { progress in
                    content(
                        progress: progress,
                        geometry: geometry,
                        width: proxy.size.width,
                        bottomInset: proxy.safeAreaInsets.bottom
                    )
                }
            }
            .background(Color(.systemBackground))
            .overlay { monthPickerScrim }
            .overlay(alignment: .top) { monthPickerPanel }
            .toolbarVisibility(.hidden, for: .navigationBar)
            // Add `.navigationDestination(for: RaceSession.self) { … }` here for race details.
        }
        .task { await viewModel.load() }
        .sensoryFeedback(.selection, trigger: viewModel.selectionFeedbackCount)
        .sensoryFeedback(.selection, trigger: snapCrossingCount)
        .sensoryFeedback(.impact(weight: .light), trigger: settleCount)
        // A soft tap as the month picker opens (not when it closes).
        .sensoryFeedback(.impact(weight: .light, intensity: 0.7), trigger: viewModel.isMonthPickerPresented) { _, isPresented in
            isPresented
        }
        .onChange(of: isGridDragActive) { _, isActive in
            // Clean up if the system cancels the gesture without calling onEnded.
            if !isActive { finishCancelledDrag() }
        }
        .onChange(of: isListDragActive) { _, isActive in
            if !isActive { finishCancelledDrag() }
        }
    }

    // MARK: Month picker

    /// Dims everything behind the picker. Tapping it closes the picker.
    @ViewBuilder
    private var monthPickerScrim: some View {
        if viewModel.isMonthPickerPresented {
            Rectangle()
                .fill(Color.black.opacity(M.monthPickerScrimOpacity))
                .ignoresSafeArea()
                .contentShape(.rect)
                .onTapGesture { dismissMonthPicker() }
                .accessibilityLabel("Close month picker")
                .accessibilityAddTraits(.isButton)
                .transition(.opacity)
        }
    }

    /// The month/year wheels, dropping down from the top over the header.
    @ViewBuilder
    private var monthPickerPanel: some View {
        if viewModel.isMonthPickerPresented {
            MonthYearPickerView(
                calendar: viewModel.calendar,
                displayedMonth: viewModel.displayedMonth,
                years: viewModel.pickerYears,
                onSelectMonth: { viewModel.showMonth(containing: $0) }
            )
            .padding(.horizontal, M.monthPickerHorizontalInset)
            .padding(.top, M.monthPickerTopInset)
            .accessibilityAddTraits(.isModal)
            // With Reduce Motion, the picker fades in place instead of growing out of the title.
            .transition(reduceMotion ? AnyTransition.opacity : AnyTransition(MonthPickerTransition()))
        }
    }

    private func toggleMonthPicker() {
        let isOpening = !viewModel.isMonthPickerPresented
        let animation = isOpening ? M.monthPickerOpenAnimation : M.monthPickerCloseAnimation
        withAnimation(reduceMotion ? M.reducedMotionFade : animation) {
            viewModel.onMonthTitleTapped()
        }
    }

    private func dismissMonthPicker() {
        withAnimation(reduceMotion ? M.reducedMotionFade : M.monthPickerCloseAnimation) {
            viewModel.dismissMonthPicker()
        }
    }

    // MARK: Layout

    private func content(progress: CGFloat, geometry: SheetGeometry, width: CGFloat, bottomInset: CGFloat) -> some View {
        let header = CalendarHeaderView(
            title: viewModel.monthTitle,
            isMonthPickerPresented: viewModel.isMonthPickerPresented,
            onTitleTapped: { toggleMonthPicker() },
            onAction: { viewModel.handleToolbarAction($0) }
        )
        let calendar = calendarArea(progress: progress, geometry: geometry, width: width)
        let top = VStack(spacing: 0) {
            header
            calendar
        }

        let screen = ZStack(alignment: .top) {
            top

            CalendarSheet(
                progress: progress,
                geometry: geometry,
                bottomOverhang: bottomInset,
                onDragChanged: { sheetDragChanged($0, geometry: geometry) },
                onDragEnded: { sheetDragEnded($0, geometry: geometry) },
                onAccessibilityAdjust: { adjustSheet($0) }
            ) {
                RaceListView(
                    viewModel: viewModel,
                    // Locked below Fullscreen too, so the list can't grab the first few points of a drag
                    // before the gesture decides it's moving the sheet.
                    isScrollDisabled: listDragMovesSheet == true || viewModel.sheetProgress > 0.001,
                    bottomInset: bottomInset + 16
                )
                .simultaneousGesture(listDrag(geometry: geometry))
            }
        }
        return screen
    }

    /// Weekday labels and the month grid. Horizontal drags change months, vertical drags move the sheet.
    private func calendarArea(progress: CGFloat, geometry: SheetGeometry, width: CGFloat) -> some View {
        let clamped = min(max(progress, 0), CalendarSheetPosition.detail.progress)
        let rowHeight = geometry.rowHeight(forProgress: progress)
        let cellWidth = max((width - 2 * M.gridHorizontalPadding) / 7, 0)
        let gridHeight = rowHeight * CGFloat(viewModel.monthLayout.rowCount)
        let strip = monthStrip(
            progress: progress,
            rowHeight: rowHeight,
            cellWidth: cellWidth,
            width: width,
            cardCapacity: geometry.cardCapacity
        )

        let stack = VStack(spacing: 0) {
            WeekdayHeaderView(symbols: viewModel.weekdaySymbols, cellWidth: cellWidth)
            strip
        }
        return stack
            .frame(height: M.weekdayRowHeight + gridHeight, alignment: .top)
            .contentShape(.rect)
            // Going to Fullscreen, the grid fades as the sheet covers it.
            .opacity(min(clamped, 1))
            .allowsHitTesting(clamped > 0.5)
            .gesture(gridDrag(geometry: geometry, width: width))
    }

    /// The displayed month, with the neighboring months beside it while paging.
    private func monthStrip(progress: CGFloat, rowHeight: CGFloat, cellWidth: CGFloat, width: CGFloat, cardCapacity: Int) -> some View {
        // Top-aligned so a neighbor with more weeks can't push the current month down while paging.
        HStack(alignment: .top, spacing: 0) {
            neighborGrid(viewModel.previousMonthLayout, progress: progress, rowHeight: rowHeight, cellWidth: cellWidth, width: width, cardCapacity: cardCapacity)

            MonthGridView(
                layout: viewModel.monthLayout,
                selectedDate: viewModel.selectedDate,
                progress: progress,
                rowHeight: rowHeight,
                cellWidth: cellWidth,
                cardCapacity: cardCapacity,
                selectionNamespace: selectionNamespace,
                onSelect: { handleDayTap($0, width: width) }
            )
            .frame(width: width)

            neighborGrid(viewModel.nextMonthLayout, progress: progress, rowHeight: rowHeight, cellWidth: cellWidth, width: width, cardCapacity: cardCapacity)
        }
        // The strip is three screens wide and centered, so the current month sits on screen.
        .frame(width: width, alignment: .center)
        .offset(x: pageOffset)
    }

    @ViewBuilder
    private func neighborGrid(_ layout: MonthLayout, progress: CGFloat, rowHeight: CGFloat, cellWidth: CGFloat, width: CGFloat, cardCapacity: Int) -> some View {
        if isPaging {
            MonthGridView(
                layout: layout,
                selectedDate: viewModel.selectedDate,
                progress: progress,
                rowHeight: rowHeight,
                cellWidth: cellWidth,
                cardCapacity: cardCapacity,
                selectionNamespace: nil,
                onSelect: { _ in }
            )
            .frame(width: width)
            .allowsHitTesting(false)
        } else {
            Color.clear.frame(width: width, height: 0)
        }
    }

    // MARK: Date selection and paging

    private func handleDayTap(_ date: Date, width: CGFloat) {
        let offset = viewModel.pageOffset(to: date)
        if offset == 0 {
            withAnimation(M.selectionAnimation) {
                viewModel.select(date)
            }
        } else {
            // Tapping a faded day from a neighboring month pages to that month.
            commitPage(offset, width: width, selecting: date)
        }
    }

    private func commitPage(_ direction: Int, width: CGFloat, selecting date: Date? = nil) {
        finishPendingPage(width: width)
        isPaging = true
        pendingPage = PendingPage(direction: direction, selecting: date)
        pageGeneration += 1
        let generation = pageGeneration
        withAnimation(M.pageAnimation) {
            pageOffset = -CGFloat(direction) * width
        } completion: {
            // A newer swipe already took over (and swapped the month itself).
            guard generation == pageGeneration else { return }
            // Swap in the new month exactly where the neighbor grid landed, without animating the swap.
            withAnimation(nil) {
                finishPendingPage(width: width)
                isPaging = false
            }
        }
    }

    /// Applies a month change whose slide is still animating, shifting the strip by one page so
    /// nothing moves on screen. Lets quick repeated swipes start from the month they're looking at.
    private func finishPendingPage(width: CGFloat) {
        guard let page = pendingPage else { return }
        pendingPage = nil
        withAnimation(nil) {
            viewModel.showAdjacentMonth(page.direction, selecting: page.selecting)
            pageOffset += CGFloat(page.direction) * width
        }
    }

    /// Slides the strip back to the current month after a swipe that didn't go far enough.
    private func cancelPaging() {
        pageGeneration += 1
        let generation = pageGeneration
        withAnimation(M.pageAnimation) {
            pageOffset = 0
        } completion: {
            // Don't hide the neighbor months if another swipe has started since.
            guard generation == pageGeneration else { return }
            isPaging = false
        }
    }

    // MARK: Gestures

    private func gridDrag(geometry: SheetGeometry, width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: M.axisLockDistance, coordinateSpace: .global)
            .updating($isGridDragActive) { _, isActive, _ in isActive = true }
            .onChanged { value in
                // Pick the axis from the first ~10 pt of movement, then stick with it.
                if gridDragAxis == nil {
                    let isHorizontal = abs(value.translation.width) > abs(value.translation.height)
                    gridDragAxis = isHorizontal ? .horizontal : .vertical
                    if isHorizontal {
                        // Take over from any page animation still running: finish its month change
                        // and keep the strip where it is, so the new swipe continues smoothly.
                        pageGeneration += 1
                        finishPendingPage(width: width)
                        isPaging = true
                    }
                    gridDragStartX = value.translation.width - pageOffset
                }
                switch gridDragAxis {
                case .horizontal:
                    // Only one neighbor month is drawn on each side, so don't drag past it.
                    pageOffset = min(max(value.translation.width - gridDragStartX, -width), width)
                case .vertical:
                    sheetDragChanged(value, geometry: geometry)
                case nil:
                    break
                }
            }
            .onEnded { value in
                let axis = gridDragAxis
                gridDragAxis = nil
                switch axis {
                case .horizontal:
                    let projected = value.predictedEndTranslation.width - gridDragStartX
                    let threshold = width * M.monthSwipeThreshold
                    if projected < -threshold {
                        commitPage(1, width: width)
                    } else if projected > threshold {
                        commitPage(-1, width: width)
                    } else {
                        cancelPaging()
                    }
                case .vertical:
                    sheetDragEnded(value, geometry: geometry)
                case nil:
                    break
                }
            }
    }

    /// Drags on the list move the sheet first:
    /// - Swiping up while the sheet is below Fullscreen lifts the sheet, then keeps scrolling the list once it's Fullscreen.
    /// - Swiping down while the sheet is below Fullscreen, or while the list is at its top, pulls the sheet down.
    /// Anything else (only possible at Fullscreen) is a normal list scroll.
    private func listDrag(geometry: SheetGeometry) -> some Gesture {
        DragGesture(minimumDistance: M.axisLockDistance, coordinateSpace: .global)
            .updating($isListDragActive) { _, isActive, _ in isActive = true }
            .onChanged { value in
                if listDragMovesSheet == nil {
                    let dy = value.translation.height
                    let isVertical = abs(dy) > abs(value.translation.width)
                    // Below Fullscreen the list never scrolls by hand: every vertical drag moves the sheet.
                    let isBelowFullscreen = viewModel.sheetProgress > 0.001
                    let pullsSheetDown = dy > 0 && (viewModel.isListAtTop || isBelowFullscreen)
                    let liftsSheet = dy < 0 && isBelowFullscreen
                    listDragMovesSheet = isVertical && (pullsSheetDown || liftsSheet)
                }
                if listDragMovesSheet == true {
                    sheetDragChanged(value, geometry: geometry, continuesIntoList: true)
                }
            }
            .onEnded { value in
                if listDragMovesSheet == true {
                    sheetDragEnded(value, geometry: geometry)
                }
                listDragMovesSheet = nil
            }
    }

    /// Moves the sheet with the finger. With `continuesIntoList`, dragging past Fullscreen scrolls the list
    /// by the extra distance instead of rubber-banding, so one swipe can lift the sheet and then scroll.
    private func sheetDragChanged(_ value: DragGesture.Value, geometry: SheetGeometry, continuesIntoList: Bool = false) {
        let translation = value.translation.height
        let drag = sheetDrag ?? SheetDragState(
            startTop: geometry.top(forProgress: viewModel.sheetProgress),
            startTranslation: translation,
            lastProgress: viewModel.sheetProgress,
            startListOffset: viewModel.listContentOffset
        )
        var updated = drag

        let desiredTop = drag.startTop + translation - drag.startTranslation
        let fullscreenTop = geometry.snapTops[CalendarSheetPosition.fullscreen.rawValue]
        let progress: CGFloat

        if continuesIntoList && desiredTop < fullscreenTop {
            // The sheet is Fullscreen. The rest of the drag scrolls the list.
            progress = CalendarSheetPosition.fullscreen.progress
            let overflow = fullscreenTop - desiredTop
            let listOffset = min(drag.startListOffset + overflow, viewModel.listMaxContentOffset)
            viewModel.scrollList(toY: max(listOffset, 0))
            if !drag.isScrollingList {
                snapCrossingCount += 1 // Tick as the sheet arrives at Fullscreen.
            }
            updated.isScrollingList = true
        } else {
            if drag.isScrollingList {
                // Dragged back down: put the list back where it was before the sheet moves again.
                viewModel.scrollList(toY: drag.startListOffset)
                updated.isScrollingList = false
            }
            progress = geometry.progress(forTop: geometry.rubberBanded(desiredTop))
            if SheetGeometry.crossesSnapPoint(from: drag.lastProgress, to: progress) {
                snapCrossingCount += 1
            }
        }

        updated.lastProgress = progress
        sheetDrag = updated
        viewModel.sheetProgress = progress
    }

    private func sheetDragEnded(_ value: DragGesture.Value, geometry: SheetGeometry) {
        guard let drag = sheetDrag else { return }
        sheetDrag = nil

        if drag.isScrollingList {
            // Released while scrolling the list at Fullscreen: let the list coast with the flick's momentum.
            let momentum = -(value.predictedEndTranslation.height - value.translation.height)
            let target = min(max(viewModel.listContentOffset + momentum, 0), viewModel.listMaxContentOffset)
            viewModel.scrollList(toY: target, animated: true)
            return
        }

        let currentTop = drag.startTop + value.translation.height - drag.startTranslation
        let target = geometry.snapTarget(
            currentTop: currentTop,
            startTop: drag.startTop,
            velocity: value.velocity.height
        )
        settle(to: target)
    }

    private func settle(to position: CalendarSheetPosition) {
        withAnimation(M.snapAnimation) {
            viewModel.sheetProgress = position.progress
        } completion: {
            settleCount += 1
        }
    }

    /// Snaps the sheet and resets paging if a drag ended without `onEnded` (for example, when cancelled).
    private func finishCancelledDrag() {
        if sheetDrag != nil {
            sheetDrag = nil
            settle(to: viewModel.sheetPosition)
        }
        if gridDragAxis == .horizontal {
            cancelPaging()
        }
        gridDragAxis = nil
        listDragMovesSheet = nil
    }

    /// VoiceOver: swipe up/down on the grabber to move between positions.
    private func adjustSheet(_ direction: AccessibilityAdjustmentDirection) {
        let current = viewModel.sheetPosition.rawValue
        let next: Int
        switch direction {
        case .increment: next = current - 1
        case .decrement: next = current + 1
        @unknown default: next = current
        }
        if let position = CalendarSheetPosition(rawValue: next) {
            settle(to: position)
        }
    }
}

/// A month change that has started sliding but hasn't been applied to the view model yet.
private struct PendingPage {
    /// -1 for the previous month, 1 for the next.
    let direction: Int
    /// The day to select in the new month, if a faded day was tapped.
    let selecting: Date?
}

// MARK: - Previews

#Preview("Dots (default)") {
    @Previewable @State var model = CalendarViewModel(dependencies: .live, initialPosition: .dots)
    TabView {
        Tab("Calendar", systemImage: "calendar") {
            CalendarScreen(viewModel: model)
        }
    }
}

#Preview("Pills") {
    @Previewable @State var model = CalendarViewModel(dependencies: .live, initialPosition: .pills)
    TabView {
        Tab("Calendar", systemImage: "calendar") {
            CalendarScreen(viewModel: model)
        }
    }
}

#Preview("Detail") {
    @Previewable @State var model = CalendarViewModel(dependencies: .live, initialPosition: .detail)
    TabView {
        Tab("Calendar", systemImage: "calendar") {
            CalendarScreen(viewModel: model)
        }
    }
}

#Preview("Fullscreen") {
    @Previewable @State var model = CalendarViewModel(dependencies: .live, initialPosition: .fullscreen)
    TabView {
        Tab("Calendar", systemImage: "calendar") {
            CalendarScreen(viewModel: model)
        }
    }
}

#Preview("Month picker open") {
    @Previewable @State var model: CalendarViewModel = {
        let model = CalendarViewModel(dependencies: .live, initialPosition: .dots)
        model.onMonthTitleTapped()
        return model
    }()
    TabView {
        Tab("Calendar", systemImage: "calendar") {
            CalendarScreen(viewModel: model)
        }
    }
}

#Preview("Dots, dark") {
    @Previewable @State var model = CalendarViewModel(dependencies: .live, initialPosition: .dots)
    TabView {
        Tab("Calendar", systemImage: "calendar") {
            CalendarScreen(viewModel: model)
        }
    }
    .preferredColorScheme(.dark)
}
