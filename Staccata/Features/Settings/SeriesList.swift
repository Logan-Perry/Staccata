//
//  SeriesList.swift
//  Staccata
//

import SwiftUI
import UIKit

/// Every series with its color and its switch. A tap on the color opens the colors to choose from under it.
/// While reordering, every row has a handle instead.
struct SeriesList: View {
    static let orderNote = "When two races are live at once, the series higher up goes first."

    let isReordering: Bool
    @State private var open: Series?
    @State private var drag: RowDrag?
    @State private var heights: [Series: CGFloat] = [:]
    /// Goes up when a row lifts and each time it passes another one.
    @State private var taps = 0
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// While a row is dragged, the others only move aside. The list itself changes when it has landed.
    private var order: [Series] { drag?.order ?? app.settings.seriesOrder }

    private var spring: Animation { reduceMotion ? .easeInOut(duration: 0.2) : Theme.spring }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(order.enumerated()), id: \.element) { index, series in
                let place = drag?.place(of: index) ?? index
                VStack(alignment: .leading, spacing: 0) {
                    row(series, place: place)
                    if open == series {
                        SwatchRow(series: series).padding(.leading, 32).padding(.bottom, 10).transition(.opacity)
                    }
                }
                .overlay(alignment: .top) { Hairline().padding(.leading, 40).opacity(place == 0 || isLifted(index) ? 0 : 1) }
                .background { if isLifted(index) { liftedCard } }
                .scaleEffect(isLifted(index) && !reduceMotion ? 1.03 : 1)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { heights[series] = $0 }
                .offset(y: drag?.offset(of: index) ?? 0)
                // The others make room. The lifted one follows the finger.
                .animation(drag == nil || drag?.index == index ? nil : spring, value: place)
                .zIndex(drag?.index == index ? 1 : 0)
            }
            Text(Self.orderNote)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            if !app.settings.palette.changed.isEmpty {
                Button("Reset Series Colors") {
                    withAnimation(.easeInOut(duration: 0.25)) { app.settings.palette = SeriesPalette() }
                }
                .buttonStyle(.plain)
                .font(.body)
                .foregroundStyle(Color(.brandAccent))
                .frame(minHeight: 44)
                .padding(.top, 4)
            }
        }
        .onChange(of: isReordering) {
            open = nil
            land()
        }
        .sensoryFeedback(.selection, trigger: app.settings.palette)
        .sensoryFeedback(.impact(weight: .light), trigger: taps)
    }

    private func row(_ series: Series, place: Int) -> some View {
        HStack(spacing: 0) {
            SeriesName(series: series).font(.headline).accessibilityHidden(true)
            Spacer(minLength: 8)
            if isReordering {
                handle(series, place: place).transition(.opacity)
            } else {
                HStack(spacing: 6) {
                    colorButton(series)
                    SeriesSwitch(series: series, isPlain: true)
                }
                .transition(.opacity)
            }
        }
        .frame(minHeight: 55)
    }

    private func colorButton(_ series: Series) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : Theme.spring) { open = open == series ? nil : series }
        } label: {
            ColorDot(color: Color(app.settings.palette.color(of: series)), size: 26, isChosen: open == series)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(series.label) color, \(app.settings.palette.name(of: series))")
        .accessibilityHint(open == series ? "Closes the colors" : "Opens the colors")
    }

    // MARK: Reordering

    private var liftedCard: some View {
        RoundedRectangle.card(18)
            .fill(Color(.card))
            .shadow(color: .black.opacity(0.18), radius: 14, y: 5)
            .padding(.horizontal, -12)
    }

    private func handle(_ series: Series, place: Int) -> some View {
        Image(systemName: "line.3.horizontal")
            .font(.title3)
            // Larger lines would not fit in the 44 points.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .foregroundStyle(Color(.inkTertiary))
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
            .gesture(HandleDrag(onStart: { lift(series) }, onMove: follow, onEnd: letGo))
            // The lines end where the switches do.
            .padding(.trailing, -10)
            .accessibilityElement()
            .accessibilityLabel(Self.spoken(series, place: place))
            .accessibilityAction(named: "Move Up") { move(series, by: -1) }
            .accessibilityAction(named: "Move Down") { move(series, by: 1) }
    }

    private static func spoken(_ series: Series, place: Int) -> String {
        "\(series.label), \(place + 1) of \(Series.allCases.count)"
    }

    private func move(_ series: Series, by step: Int) {
        land()
        withAnimation(spring) { app.settings.move(series, by: step) }
        let place = app.settings.seriesOrder.rank(of: series)
        AccessibilityNotification.Announcement(Self.spoken(series, place: place)).post()
    }

    private func isLifted(_ index: Int) -> Bool { drag?.index == index && drag?.isHeld == true }

    private func lift(_ series: Series) {
        // The last row may still be on its way down.
        land()
        let order = app.settings.seriesOrder
        guard let index = order.firstIndex(of: series) else { return }
        withAnimation(spring) { drag = RowDrag(order: order, index: index, heights: order.map { heights[$0] ?? 55 }) }
        taps += 1
    }

    private func follow(_ distance: CGFloat) {
        guard var moved = drag, moved.isHeld else { return }
        let before = moved.target
        moved.distance = distance
        drag = moved
        if moved.target != before { taps += 1 }
    }

    /// Saved at once. The row still slides into its place.
    private func letGo(isCancelled: Bool) {
        guard var landing = drag, landing.isHeld else { return }
        if isCancelled { landing.distance = 0 }
        landing.settle()
        if landing.result != app.settings.seriesOrder { app.settings.seriesOrder = landing.result }
        let id = landing.id
        withAnimation(spring) { drag = landing } completion: {
            if drag?.id == id { land() }
        }
    }

    /// Everything is where the new order puts it, so the list can take over without anything moving.
    private func land() {
        guard drag != nil else { return }
        withTransaction(\.disablesAnimations, true) { drag = nil }
    }
}

/// Which rows make room while one is dragged, as plain math.
struct RowDrag: Equatable {
    let id = UUID()
    /// The order when the drag began.
    let order: [Series]
    /// The dragged row in it.
    let index: Int
    let heights: [CGFloat]
    /// How far the finger has moved.
    var distance: CGFloat = 0
    private(set) var isHeld = true

    private func top(of index: Int) -> CGFloat { heights.prefix(index).reduce(0, +) }

    /// The row goes a little past the ends of the list, but no further.
    private var shift: CGFloat {
        let up = -top(of: index), down = top(of: heights.count) - top(of: index + 1)
        return min(max(distance, up - 10), down + 10)
    }

    /// Where the row would land. It passes another one when its edge is past the middle of it.
    var target: Int {
        let start = top(of: index) + shift, end = start + heights[index]
        let above = (0..<index).count { start < top(of: $0) + heights[$0] / 2 }
        let below = (index + 1..<heights.count).count { end > top(of: $0) + heights[$0] / 2 }
        return index - above + below
    }

    /// The place of a row as it looks now.
    func place(of row: Int) -> Int {
        if row == index { return target }
        if row < index { return row >= target ? row + 1 : row }
        return row <= target ? row - 1 : row
    }

    /// How far a row is from where the list has it.
    func offset(of row: Int) -> CGFloat {
        if row == index { return shift }
        return CGFloat(place(of: row) - row) * heights[index]
    }

    /// Lets the row go to the place it is over.
    mutating func settle() {
        let target = target
        distance = target < index ? top(of: target) - top(of: index) : top(of: target + 1) - top(of: index + 1)
        isHeld = false
    }

    var result: [Series] {
        var result = order
        result.insert(result.remove(at: index), at: target)
        return result
    }
}

/// A drag that begins as soon as the handle is touched, so the page under it does not scroll.
private struct HandleDrag: UIGestureRecognizerRepresentable {
    let onStart: () -> Void
    /// Called with the distance moved up or down.
    let onMove: (CGFloat) -> Void
    /// Called with whether the system took the touch away.
    let onEnd: (Bool) -> Void

    final class Coordinator { var start: CGFloat = 0 }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let recognizer = UILongPressGestureRecognizer()
        recognizer.minimumPressDuration = 0
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UILongPressGestureRecognizer, context: Context) {
        // In the window, because the handle itself moves along.
        let y = recognizer.location(in: nil).y
        switch recognizer.state {
        case .began:
            context.coordinator.start = y
            onStart()
        case .changed: onMove(y - context.coordinator.start)
        case .ended: onEnd(false)
        case .cancelled, .failed: onEnd(true)
        default: break
        }
    }
}

/// The eight colors, and any other with the system's picker. Nine do not fit in one row, so there are two.
private struct SwatchRow: View {
    let series: Series
    /// What the picker is at while a finger still moves in it.
    @State private var picked: Color?
    @Environment(AppModel.self) private var app

    var body: some View {
        let chosen = app.settings.palette.color(of: series), swatch = SeriesSwatch(chosen)
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 5), spacing: 0) {
            ForEach(SeriesSwatch.allCases) { choice in
                Button {
                    picked = nil
                    app.settings.palette.set(choice.color, for: series)
                } label: {
                    ColorDot(color: Color(choice.color), size: 28, isChosen: choice == swatch)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(choice.rawValue.capitalized)
                .accessibilityAddTraits(choice == swatch ? .isSelected : [])
            }
            ColorPicker("Any color", selection: Binding(get: { picked ?? Color(chosen) }, set: { picked = $0 }), supportsOpacity: false)
                .labelsHidden()
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        // Every picture gets the new color, so this waits until the finger rests.
        .task(id: picked) {
            guard let picked else { return }
            try? await Task.sleep(for: .seconds(0.25))
            guard !Task.isCancelled else { return }
            app.settings.palette.set(SeriesColor(picked), for: series)
        }
    }
}

private extension SeriesColor {
    /// The nearest color in sRGB. The picker can also give wider ones.
    init(_ color: Color) {
        let space = CGColorSpace(name: CGColorSpace.sRGB)
        let parts = space.flatMap { UIColor(color).cgColor.converted(to: $0, intent: .defaultIntent, options: nil) }?.components ?? []
        self.init(red: parts.first ?? 0, green: parts.count > 2 ? parts[1] : parts.first ?? 0, blue: parts.count > 2 ? parts[2] : parts.first ?? 0)
    }
}
