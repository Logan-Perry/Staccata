//
//  WidgetParts.swift
//  StaccataWidgets
//

import SwiftUI
import WidgetKit

extension View {
    /// The color of a title.
    func ink() -> some View { modifier(WidgetInk(isSecondary: false)) }

    /// The color of the line under it.
    func inkSecondary() -> some View { modifier(WidgetInk(isSecondary: true)) }

    /// What every widget has: the card, where a tap leads, and one sentence for VoiceOver.
    func widgetCard(link: AppLink?) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .widgetURL(link?.url)
            .containerBackground(for: .widget) { Color(.card) }
    }

    /// The same on the Lock Screen, where there is no card.
    func lockWidget(link: AppLink?) -> some View {
        widgetURL(link?.url).containerBackground(for: .widget) { Color.clear }
    }

    func oneSentence(_ text: String) -> some View {
        accessibilityElement(children: .ignore).accessibilityLabel(text)
    }
}

/// Clear and tinted widgets only keep how solid a color is, so there the second line is see-through instead of gray.
private struct WidgetInk: ViewModifier {
    let isSecondary: Bool
    @Environment(\.widgetRenderingMode) private var mode

    func body(content: Content) -> some View {
        if mode == .fullColor {
            content.foregroundStyle(isSecondary ? Color(.inkSecondary) : Color(.ink))
        } else {
            content.foregroundStyle(.primary.opacity(isSecondary ? 0.7 : 1))
        }
    }
}

/// "LIVE". A plain label without colors.
struct LiveLabel: View {
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        let text = Text("LIVE").font(.footnote.bold()).fixedSize()
        if mode == .fullColor {
            text.foregroundStyle(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(Color(.brandRed), in: .rect(cornerRadius: 7, style: .continuous))
        } else {
            text.foregroundStyle(.primary)
        }
    }
}

/// White with a dark number. Without colors the number is cut out.
private struct WidgetBall: View {
    let position: Int
    @ScaledMetric(relativeTo: .subheadline) private var size = 22.0
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        if mode == .fullColor {
            PositionBall(position: position, size: 22)
        } else {
            Image(systemName: "\(position).circle.fill").resizable().frame(width: size, height: size).foregroundStyle(.primary)
        }
    }
}

/// The first three of a race or a season.
struct ThreeRows: View {
    struct Row: Identifiable {
        let id: Int
        let name: String
        var value: String?
    }

    let title: String
    let rows: [Row]

    var body: some View {
        // Fewer rows with larger text, never half a row.
        ViewThatFits(in: .vertical) {
            list(3)
            list(3, spacing: 5)
            list(2)
            list(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(16)
        // Points leave less room for the names, which are never cut off.
        .dynamicTypeSize(...(rows.contains { $0.value != nil } ? DynamicTypeSize.xLarge : .accessibility1))
    }

    private func list(_ count: Int, spacing: CGFloat = 10) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(title).font(.headline).ink().lineLimit(1).minimumScaleFactor(0.7).padding(.bottom, 4)
            ForEach(rows.prefix(count)) { row in
                HStack(spacing: 0) {
                    WidgetBall(position: row.id).padding(.trailing, row.value == nil ? 8 : 6)
                    Text(row.name).font(.subheadline.weight(.semibold)).ink().lineLimit(1).minimumScaleFactor(0.5)
                    Spacer(minLength: 5)
                    if let value = row.value { Text(value).font(.subheadline).monospacedDigit().inkSecondary().fixedSize() }
                }
            }
        }
    }
}

/// A title, a line under it, and a picture that takes the room that is left.
struct PictureWidget<Picture: View>: View {
    let title: String
    let detail: String
    var isLive = false
    /// Gets the width it may have.
    @ViewBuilder let picture: (CGFloat) -> Picture

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                // The name goes before the label when there is no room for both.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) {
                        name
                        Spacer(minLength: 0)
                        if isLive { LiveLabel().dynamicTypeSize(...DynamicTypeSize.xLarge) }
                    }
                    name.minimumScaleFactor(0.5)
                }
                Text(detail).font(.subheadline).inkSecondary().minimumScaleFactor(0.5).dynamicTypeSize(...DynamicTypeSize.xxLarge)
            }
            .lineLimit(1)
            .padding(.horizontal, 16)
            GeometryReader { proxy in
                // The pictures have room around them for a shadow, which may reach over the text and the edge.
                let width = min(proxy.size.width - 8, proxy.size.height * 1.25 * 4 / 3)
                if proxy.size.height > 40 {
                    picture(width).position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                }
            }
        }
        .padding(.top, 14)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private var name: some View { Text(title).font(.title3.weight(.semibold)).ink() }
}

struct NothingYet: View {
    let text: String

    var body: some View {
        Text(text).font(.headline).ink().padding(16)
    }
}
