//
//  NewsShelf.swift
//  Staccata
//

import SwiftUI

/// Where the helmets are now. With Reduce Motion they do not move: the row scrolls away, and the small ones
/// fade in when it is gone.
private struct ShelfPlace {
    let dock: ShelfDock
    let y: CGFloat
    let reduceMotion: Bool

    private var isParked: Bool { y >= 50 }

    func cell(_ index: Int) -> ShelfDock.Cell {
        guard reduceMotion else { return dock.cell(index, at: y) }
        guard !isParked else { return dock.cell(index, at: ShelfDock.end) }
        var cell = dock.cell(index, at: 0)
        cell.frame.origin.y -= y
        return cell
    }

    var opacity: CGFloat {
        guard reduceMotion else { return 1 }
        return min(1, max(0, isParked ? (y - 50) / 30 : (50 - y) / 30))
    }

    var nameOpacity: CGFloat { reduceMotion ? (isParked ? 0 : 1) : dock.nameOpacity(at: y) }
    var barOpacity: CGFloat { reduceMotion ? (isParked ? opacity : 0) : dock.barOpacity(at: y) }
}

/// The helmets and the glass bar behind them, drawn above the page. They are only pictures: `ShelfButtons`
/// has the buttons, because a drag that starts on a button up here would not scroll the page.
struct ShelfHelmets: View {
    let filters: [NewsFilter]
    let chosen: Series?
    let dock: ShelfDock
    let scroll: TodayScroll
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let place = ShelfPlace(dock: dock, y: scroll.y, reduceMotion: reduceMotion)
        ZStack(alignment: .topLeading) {
            if place.barOpacity > 0 {
                Color.clear
                    .frame(width: dock.bar.width, height: dock.bar.height)
                    .glassEffect(.regular, in: .capsule)
                    .opacity(place.barOpacity)
                    .offset(x: dock.bar.minX, y: dock.bar.minY)
            }
            ForEach(Array(filters.enumerated()), id: \.element.id) { index, filter in
                helmet(filter, cell: place.cell(index), nameOpacity: place.nameOpacity)
            }
            .opacity(place.opacity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func helmet(_ filter: NewsFilter, cell: ShelfDock.Cell, nameOpacity: CGFloat) -> some View {
        let isChosen = filter.series == chosen
        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: cell.fillRadius, style: .continuous)
                .fill(Color(.surfaceFill))
                .frame(width: cell.fill.width, height: cell.fill.height)
                .offset(x: cell.fill.minX, y: cell.fill.minY)
                .opacity(isChosen ? 1 : 0)
            Image(filter.series.smallHelmet)
                .resizable()
                .frame(width: cell.picture.width, height: cell.picture.height)
                .offset(x: cell.picture.minX, y: cell.picture.minY)
            if nameOpacity > 0 {
                Text(filter.label)
                    .font(.footnote.weight(isChosen ? .semibold : .regular))
                    .foregroundStyle(isChosen ? Color(.ink) : Color(.inkSecondary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    // The longest name has no more room than this. Any larger, and the names would differ in size.
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .padding(.horizontal, 3)
                    .padding(.bottom, 6)
                    .frame(width: cell.frame.width, height: cell.frame.height, alignment: .bottom)
                    .opacity(nameOpacity)
            }
        }
        .frame(width: cell.frame.width, height: cell.frame.height, alignment: .topLeading)
        .offset(x: cell.frame.minX, y: cell.frame.minY)
    }
}

/// The buttons under the helmets. They are part of the page, so a drag on one scrolls it, and follow the
/// helmets by moving against the scrolling. Goes at the place where the row rests.
struct ShelfButtons: View {
    let filters: [NewsFilter]
    let chosen: Series?
    let dock: ShelfDock
    let scroll: TodayScroll
    let onChoose: (Series) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let place = ShelfPlace(dock: dock, y: scroll.y, reduceMotion: reduceMotion)
        let shift = scroll.y - dock.restTop
        ZStack(alignment: .topLeading) {
            if place.barOpacity >= 0.5 {
                // Nothing behind the glass can be tapped through it.
                Color.clear
                    .contentShape(Capsule())
                    .frame(width: dock.bar.width, height: dock.bar.height)
                    .onTapGesture {}
                    .offset(x: dock.bar.minX, y: dock.bar.minY + shift)
                    .accessibilityHidden(true)
            }
            ForEach(Array(filters.enumerated()), id: \.element.id) { index, filter in
                let frame = place.cell(index).frame
                Button {
                    onChoose(filter.series)
                } label: {
                    Color.clear
                        .frame(width: frame.width, height: frame.height)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .helmetAccessibility(filter, isChosen: filter.series == chosen)
                .offset(x: frame.minX, y: frame.minY + shift)
            }
        }
    }
}

/// The helmets with large text: a normal row that swipes sideways and scrolls away with the page.
struct LargeShelf: View {
    let filters: [NewsFilter]
    let chosen: Series?
    let onChoose: (Series) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(filters) { filter in
                    let isChosen = filter.series == chosen
                    Button {
                        onChoose(filter.series)
                    } label: {
                        VStack(spacing: 4) {
                            Image(filter.series.smallHelmet)
                                .resizable()
                                .frame(width: 63, height: 63 * ShelfDock.pictureRatio)
                            Text(filter.label)
                                .font(.footnote.weight(isChosen ? .semibold : .regular))
                                .foregroundStyle(isChosen ? Color(.ink) : Color(.inkSecondary))
                                .fixedSize()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(isChosen ? Color(.surfaceFill) : .clear, in: .rect(cornerRadius: 22, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .helmetAccessibility(filter, isChosen: isChosen)
                }
            }
        }
        .contentMargins(.horizontal, 8, for: .scrollContent)
        .scrollIndicators(.hidden)
    }
}

/// The large title. It rests where the title of every tab does, and is gone before the helmets get there.
struct NewsTitle: View {
    let scroll: TodayScroll

    var body: some View {
        let opacity = min(1, max(0, (22 - scroll.y) / 22))
        Text("News")
            .font(.largeTitle.bold())
            .foregroundStyle(Color(.ink))
            .lineLimit(1)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .scenePadding(.leading)
            .opacity(opacity)
            .offset(y: -scroll.y)
            .alignmentGuide(.top) { $0[VerticalAlignment.center] - PageHeader.buttonCenter - PageHeader.drop }
            .allowsHitTesting(false)
            .accessibilityAddTraits(.isHeader)
            .accessibilityHidden(opacity == 0)
    }
}

/// Moves up with the first bit of scrolling, like on the other tabs.
struct NewsProfileButton: View {
    let scroll: TodayScroll

    var body: some View {
        ProfileButton()
            // Buttons in a bar do not grow with the text.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .scenePadding(.trailing)
            .offset(y: PageHeader.drop - min(max(scroll.y, 0), PageHeader.drop))
            .alignmentGuide(.top) { $0[VerticalAlignment.center] - PageHeader.buttonCenter }
    }
}

extension Series {
    var smallHelmet: String { "helmet-small-\(rawValue.lowercased())" }
}

private extension View {
    func helmetAccessibility(_ filter: NewsFilter, isChosen: Bool) -> some View {
        accessibilityLabel("\(filter.label) news")
            .accessibilityHint(isChosen ? "Shows every series" : "Shows only this series")
            .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
