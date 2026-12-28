//
//  Theme.swift
//  Staccata
//

import SwiftUI

/// Spacing and motion shared by every screen.
enum Theme {
    /// Cards and controls start this far from the screen edge.
    static let margin: CGFloat = 16
    /// Headings and loose text start this far from the screen edge.
    static let textMargin: CGFloat = 20

    static let spring = Animation.spring(response: 0.45, dampingFraction: 0.86)
    static let press = Animation.spring(response: 0.28, dampingFraction: 0.8)
    /// Quicker than letting go, so a card answers the finger at once.
    static let pressDown = Animation.spring(response: 0.16, dampingFraction: 0.9)
}

extension Series {
    /// Large areas.
    var color: SeriesStyle { SeriesStyle(series: self, role: .fill) }

    /// Small marks on a page, which need more contrast than a filled card.
    var tickColor: SeriesStyle { SeriesStyle(series: self, role: .mark) }

    /// Progress bars, which have to stand out from the card.
    var barColor: SeriesStyle { SeriesStyle(series: self, role: .bar) }

    /// Text on the black of the Dynamic Island.
    var islandColor: SeriesStyle { SeriesStyle(series: self, role: .island) }

    /// Text and marks on top of the series color.
    var onColor: SeriesStyle { SeriesStyle(series: self, role: .onFill) }

    /// The picture of its big helmet, which always has a white stripe. Sky is not a color to paint your own with.
    var helmetBody: String {
        switch self {
        case .f1: "red"
        case .wec: "blue"
        case .imsa: "green"
        case .indycar: "purple"
        case .nascar: "sky"
        case .gtwc: "gold"
        }
    }
}

/// The color of a series, as the person chose it. A chosen color can be anything, so where it has to be read it is
/// made darker or lighter until it can be.
nonisolated struct SeriesStyle: ShapeStyle {
    enum Role: Sendable { case fill, onFill, mark, bar, island }

    let series: Series
    let role: Role
    /// The backgrounds that are hardest to stand out from.
    private static let light = SeriesColor(red: 0.945, green: 0.945, blue: 0.945)
    private static let dark = SeriesColor(red: 0.11, green: 0.11, blue: 0.118)

    func resolve(in environment: EnvironmentValues) -> Color {
        guard let custom = environment.seriesPalette.custom(series) else { return standard }
        let background = environment.colorScheme == .dark ? Self.dark : Self.light
        let marks = environment.colorSchemeContrast == .increased ? 4.5 : 3.0
        return switch role {
        case .fill: Color(custom)
        case .onFill: Color(custom.onTop)
        case .mark, .bar: Color(custom.readable(on: background, ratio: marks))
        case .island: Color(custom.readable(on: .black, ratio: 4.5))
        }
    }

    /// The colors we drew for the defaults. By name, because the generated ones belong to the main thread.
    private var standard: Color {
        switch (role, series) {
        case (.fill, .f1), (.bar, .f1): Color("SeriesF1")
        case (.fill, .wec), (.bar, .wec): Color("SeriesWEC")
        case (.fill, .imsa), (.bar, .imsa): Color("SeriesIMSA")
        case (.fill, .indycar), (.bar, .indycar): Color("SeriesIndyCar")
        case (.fill, .nascar), (.bar, .nascar): Color("SeriesNASCAR")
        case (.fill, .gtwc), (.bar, .gtwc): Color("SeriesGTWC")
        case (.mark, .f1), (.island, .f1): Color("BrandAccent")
        case (.mark, .wec), (.island, .wec): Color("TicksWEC")
        case (.mark, .imsa), (.island, .imsa): Color("TicksIMSA")
        case (.mark, .indycar), (.island, .indycar): Color("TicksIndyCar")
        case (.mark, .nascar), (.island, .nascar): Color("TicksNASCAR")
        case (.mark, .gtwc), (.island, .gtwc): Color("TicksGTWC")
        case (.onFill, .nascar): Color("OnSky")
        case (.onFill, .gtwc): Color("OnGold")
        case (.onFill, _): .white
        }
    }
}

nonisolated extension Color {
    init(_ color: SeriesColor) { self.init(.sRGB, red: color.red, green: color.green, blue: color.blue) }
}

extension RoundedRectangle {
    static func card(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }
}

// MARK: - Cards

private struct CardBackground<S: InsettableShape>: ViewModifier {
    let shape: S
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shade = Color(red: 20 / 255, green: 20 / 255, blue: 30 / 255)
        content.background {
            shape
                .fill(Color(.card))
                .shadow(color: shade.opacity(colorScheme == .dark ? 0 : 0.05), radius: 9, y: 6)
        }
    }
}

extension View {
    /// The solid card used for content. One flat color, with a soft shadow in light mode only.
    func cardBackground(radius: CGFloat) -> some View {
        modifier(CardBackground(shape: RoundedRectangle.card(radius)))
    }

    func cardBackground(in shape: some InsettableShape) -> some View {
        modifier(CardBackground(shape: shape))
    }

    /// Runs an animation only when Reduce Motion is off.
    func motion<Value: Equatable>(_ animation: Animation, value: Value) -> some View {
        modifier(MotionModifier(animation: animation, value: value))
    }
}

private struct MotionModifier<Value: Equatable>: ViewModifier {
    let animation: Animation
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}

/// A separator line.
struct Hairline: View {
    var color = Color(.hairline)

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: 0.5)
            .accessibilityHidden(true)
    }
}
