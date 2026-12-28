//
//  Cards.swift
//  Staccata
//

import SwiftUI

extension View {
    /// The flat card on a panel. It has no shadow, because it lies in the panel and not above it.
    func panelCard(radius: CGFloat = 34) -> some View {
        background(Color(.panelCard), in: RoundedRectangle.card(radius))
    }

    /// The card on a page or on a panel, for parts that are used on both.
    @ViewBuilder
    func card(onPanel: Bool, radius: CGFloat = 34) -> some View {
        if onPanel { panelCard(radius: radius) } else { cardBackground(radius: radius) }
    }
}

/// What matters now about a race: a title and a few words.
struct NoteCard: View {
    let note: RaceNote
    var onPanel = false

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(note.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color(.ink))
            Text(note.detail)
                .font(.body)
                .foregroundStyle(Color(.inkSecondary))
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .card(onPanel: onPanel)
        .padding(.horizontal, Theme.margin)
        .accessibilityElement(children: .combine)
    }
}

/// One fact in the grid of two: a label with a symbol, a big value and a line that explains it.
struct SmallFact: Hashable {
    let symbol: String
    let label: String
    let value: String
    var detail: String?
}

/// Small cards in a grid of two, and one below the other with large text.
struct FactGrid: View {
    let facts: [SmallFact]
    var valueFont = Font.title.bold()
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        // Not a lazy grid, which would jump to its new place while a list above it closes.
        Grid(horizontalSpacing: 10, verticalSpacing: 10) {
            ForEach(Array(stride(from: 0, to: facts.count, by: columns)), id: \.self) { start in
                GridRow {
                    ForEach(facts[start..<min(start + columns, facts.count)], id: \.self) { card($0) }
                    if columns == 2, start == facts.count - 1 { Color.clear.gridCellUnsizedAxes(.vertical) }
                }
            }
        }
        .padding(.horizontal, Theme.margin)
    }

    private func card(_ fact: SmallFact) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 7) {
                Image(systemName: fact.symbol).frame(minWidth: 18)
                Text(fact.label)
            }
            .font(.subheadline)
            .foregroundStyle(Color(.inkSecondary))
            Spacer(minLength: 12)
            Text(fact.value)
                .font(valueFont)
                .monospacedDigit()
                .foregroundStyle(Color(.ink))
                .minimumScaleFactor(0.6)
            if let detail = fact.detail {
                Spacer(minLength: 10)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: fact.detail == nil ? 104 : 140, maxHeight: .infinity, alignment: .topLeading)
        .panelCard(radius: 26)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([fact.label, fact.value, fact.detail].compactMap(\.self).joined(separator: ", "))
    }
}

/// Cards that swipe sideways and always stop at one, in the middle of the screen with a bit of the next card on
/// both sides. The first and the last one have nothing beside them, so they line up with the cards under them.
///
/// Not a scroll view, because the system does not let us choose how one comes to rest.
struct CardRow<Item: Identifiable, Card: View>: View where Item.ID: Hashable & Sendable {
    let items: [Item]
    let width: CGFloat
    @Binding var selection: Item.ID?
    @ViewBuilder let card: (Item) -> Card

    /// How far the row is from where the selected card rests.
    @State private var drag: CGFloat = 0
    /// Where the finger was when the row started to follow it.
    @State private var dragStart: CGFloat?
    @State private var shown = ShownOffset()

    private var layout: CardRowLayout { CardRowLayout(count: items.count, width: width) }
    private var index: Int { items.firstIndex { $0.id == selection } ?? 0 }

    var body: some View {
        HStack(alignment: .top, spacing: CardRowLayout.spacing) {
            ForEach(items) { item in
                card(item).frame(width: layout.cardWidth).frame(maxHeight: .infinity, alignment: .top)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .modifier(RowOffset(x: drag - layout.offset(of: index), shown: shown))
        .padding(.leading, Theme.margin)
        // The cards that do not fit must not make the page wider.
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .gesture(HorizontalPan(onDrag: follow, onRelease: release))
        .accessibilityElement(children: .contain)
        .accessibilityScrollAction { edge in
            if edge == .trailing { move(by: 1) } else if edge == .leading { move(by: -1) }
        }
        .accessibilityActions {
            if index < items.count - 1 { Button("Next Card") { move(by: 1) } }
            if index > 0 { Button("Previous Card") { move(by: -1) } }
        }
    }

    private func follow(_ distance: CGFloat) {
        guard items.count > 1 else { return }
        // A row that is still sliding is caught where it is.
        let start = dragStart ?? distance - (shown.x + layout.offset(of: index))
        dragStart = start
        drag = layout.drag(distance - start, at: index)
    }

    private func release(distance: CGFloat, speed: CGFloat) {
        guard let start = dragStart else { return }
        dragStart = nil
        let isCalledOff = distance == 0 && speed == 0
        move(by: isCalledOff ? 0 : layout.step(distance: distance - start, speed: speed))
    }

    private func move(by step: Int) {
        guard !items.isEmpty else { return }
        let next = min(max(0, index + step), items.count - 1)
        withAnimation(CardRowLayout.settle) {
            if next != index { selection = items[next].id }
            drag = 0
        }
    }
}

/// Where the cards of a row rest, and when a swipe is enough for the next one.
struct CardRowLayout {
    static let spacing: CGFloat = 10
    static let settle = Animation.spring(response: 0.35, dampingFraction: 0.9)
    /// The part of the width a swipe has to be heading for.
    static let swipeThreshold: CGFloat = 0.3

    let count: Int
    let width: CGFloat

    /// The next card shows at the edge. One alone is as wide as the cards under it.
    var cardWidth: CGFloat { max(0, width - 2 * Theme.margin - (count > 1 ? 28 : 0)) }

    private var step: CGFloat { cardWidth + Self.spacing }

    /// How far the row has moved to the left when this card is at rest.
    func offset(of index: Int) -> CGFloat {
        let centered = CGFloat(index) * step + Theme.margin - (width - cardWidth) / 2
        let end = CGFloat(count) * step - Self.spacing + 2 * Theme.margin - width
        return min(max(0, centered), max(0, end))
    }

    /// Follows the finger to the next card and no further, and gives way a little where there is none.
    func drag(_ distance: CGFloat, at index: Int) -> CGFloat {
        let hasNext = distance > 0 ? index > 0 : index < count - 1
        return min(max(hasNext ? distance : distance * 0.3, -step), step)
    }

    /// 1 for the next card, -1 for the one before and 0 to go back.
    func step(distance: CGFloat, speed: CGFloat) -> Int {
        // Where the finger was heading, so a short flick is enough.
        let goal = distance + speed * 0.25
        guard abs(goal) > width * Self.swipeThreshold else { return 0 }
        return goal < 0 ? 1 : -1
    }
}

/// Where the row is on the screen right now, also halfway through an animation.
private final class ShownOffset {
    var x: CGFloat = 0
}

private struct RowOffset: ViewModifier, Animatable {
    var x: CGFloat
    let shown: ShownOffset

    var animatableData: CGFloat {
        get { x }
        set { x = newValue }
    }

    func body(content: Content) -> some View {
        shown.x = x
        return content.offset(x: x)
    }
}
