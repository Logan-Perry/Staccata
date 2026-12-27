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

/// Cards that swipe sideways and always stop at one. The last one ends in line with the cards under it,
/// because the space at both ends is the same.
struct CardRow<Item: Identifiable, Card: View>: View where Item.ID: Hashable & Sendable {
    let items: [Item]
    let width: CGFloat
    @Binding var selection: Item.ID?
    @ViewBuilder let card: (Item) -> Card

    /// The next card shows at the edge. One alone is as wide as the cards under it.
    private var cardWidth: CGFloat { max(0, width - 2 * Theme.margin - (items.count > 1 ? 28 : 0)) }

    var body: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(items) { item in
                    card(item).frame(width: cardWidth).frame(maxHeight: .infinity, alignment: .top)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, Theme.margin, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $selection)
        .scrollIndicators(.hidden)
        .scrollClipDisabled()
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
    }
}
