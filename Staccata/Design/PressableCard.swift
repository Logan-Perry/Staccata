//
//  PressableCard.swift
//  Staccata
//

import SwiftUI
import UIKit

/// Shrinks a custom button or card slightly while it is pressed.
struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PressableLabel(isPressed: configuration.isPressed) { configuration.label }
    }
}

extension ButtonStyle where Self == PressableButtonStyle {
    static var pressable: PressableButtonStyle { PressableButtonStyle() }
}

private struct PressableLabel<Label: View>: View {
    let isPressed: Bool
    @ViewBuilder let label: Label

    @State private var looksPressed = false
    @State private var pressedAt = ContinuousClock.now
    @State private var release: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// A quick tap is over before the card has moved, so the press stays at least this long.
    private static var shortestPress: Duration { .seconds(0.11) }

    var body: some View {
        label
            .contentShape(Rectangle())
            .background { InstantTouches().accessibilityHidden(true) }
            .scaleEffect(looksPressed && !reduceMotion ? 0.965 : 1)
            .opacity(looksPressed && reduceMotion ? 0.7 : 1)
            .animation(reduceMotion ? nil : looksPressed ? Theme.pressDown : Theme.press, value: looksPressed)
            .onChange(of: isPressed) { _, isPressed in
                release?.cancel()
                if isPressed {
                    pressedAt = .now
                    looksPressed = true
                } else {
                    release = Task {
                        try? await Task.sleep(until: pressedAt + Self.shortestPress)
                        if !Task.isCancelled { looksPressed = false }
                    }
                }
            }
    }
}

/// Scroll views hold back touches for a moment to see if they turn into a scroll, which makes cards feel slow.
/// This turns that off for the scroll views around a card. Scrolling still cancels the press.
private struct InstantTouches: UIViewRepresentable {
    func makeUIView(context: Context) -> Finder { Finder() }
    func updateUIView(_ view: Finder, context: Context) {}

    final class Finder: UIView {
        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            var next = superview
            while let view = next {
                (view as? UIScrollView)?.delaysContentTouches = false
                next = view.superview
            }
        }
    }
}
