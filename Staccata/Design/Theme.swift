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
    /// Circuit pictures run this far off each side of the screen.
    static let circuitBleed: CGFloat = 9

    static let spring = Animation.spring(response: 0.45, dampingFraction: 0.86)
    static let press = Animation.spring(response: 0.28, dampingFraction: 0.8)
}

extension Series {
    var color: Color {
        switch self {
        case .f1: Color(.seriesF1)
        case .wec: Color(.seriesWEC)
        case .imsa: Color(.seriesIMSA)
        case .indycar: Color(.seriesIndyCar)
        case .gtwc: Color(.seriesGTWC)
        }
    }

    /// Text and marks on top of the series color.
    var onColor: Color { self == .gtwc ? Color(.onGold) : .white }
}

extension RoundedRectangle {
    static func card(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }
}

// MARK: - Card, shadow and rim

private struct CardShadow: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shade = Color(red: 40 / 255, green: 28 / 255, blue: 16 / 255)
        content
            .shadow(color: shade.opacity(colorScheme == .dark ? 0 : 0.04), radius: 1, y: 1)
            .shadow(color: shade.opacity(colorScheme == .dark ? 0 : 0.05), radius: 10, y: 6)
    }
}

private struct CardBackground<S: InsettableShape>: ViewModifier {
    let shape: S
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content.background {
            shape
                .fill(Color(.card))
                .modifier(CardShadow())
                .overlay {
                    if colorScheme == .dark {
                        shape.strokeBorder(.white.opacity(0.06), lineWidth: 0.5)
                    }
                }
        }
    }
}

extension View {
    /// The solid card used for content.
    func cardBackground(radius: CGFloat) -> some View {
        modifier(CardBackground(shape: RoundedRectangle.card(radius)))
    }

    func cardBackground(in shape: some InsettableShape) -> some View {
        modifier(CardBackground(shape: shape))
    }

    /// The translucent panel that overlaps a circuit picture.
    func materialPanel(radius: CGFloat) -> some View {
        background {
            RoundedRectangle.card(radius)
                .fill(.regularMaterial)
                .modifier(CardShadow())
        }
    }

    /// A light edge for colored cards and filled buttons.
    func lightRim(in shape: some InsettableShape) -> some View {
        overlay {
            shape
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.55), location: 0),
                            .init(color: .white.opacity(0.10), location: 0.30),
                            .init(color: .white.opacity(0), location: 0.50),
                            .init(color: .white.opacity(0.10), location: 0.72),
                            .init(color: .white.opacity(0.55), location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.2
                )
                .allowsHitTesting(false)
        }
    }

    /// A card filled with a series color.
    func seriesCard(_ series: Series, radius: CGFloat) -> some View {
        background(series.color)
            .clipShape(RoundedRectangle.card(radius))
            .lightRim(in: RoundedRectangle.card(radius))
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

/// The large hero text for winners and start times.
struct HeroText: View {
    let text: String
    @ScaledMetric(relativeTo: .largeTitle) private var size = 40.0

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .bold))
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }
}

// MARK: - Buttons

/// Shrinks a custom button or card slightly while it is pressed.
struct PressableButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed && reduceMotion ? 0.7 : 1)
            .animation(reduceMotion ? nil : Theme.press, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableButtonStyle {
    static var pressable: PressableButtonStyle { PressableButtonStyle() }
}
