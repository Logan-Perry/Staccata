//
//  VerticalPinch.swift
//  Staccata
//

import SwiftUI
import UIKit

/// A pinch that reports where the fingers are, so what is between them can stay there.
struct VerticalPinch: UIGestureRecognizerRepresentable {
    struct Touch {
        /// How much the fingers have spread since the start.
        let scale: CGFloat
        /// The middle of the fingers, in the view and on the screen.
        let localY: CGFloat
        let screenY: CGFloat
    }

    let onStart: (Touch) -> Void
    let onChange: (Touch) -> Void
    let onEnd: () -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPinchGestureRecognizer {
        let recognizer = UIPinchGestureRecognizer()
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPinchGestureRecognizer, context: Context) {
        let touch = Touch(
            scale: recognizer.scale,
            localY: context.converter.localLocation.y,
            screenY: recognizer.location(in: nil).y
        )
        switch recognizer.state {
        case .began: onStart(touch)
        // With one finger left, the middle jumps to that finger.
        case .changed where recognizer.numberOfTouches > 1: onChange(touch)
        case .ended, .cancelled, .failed: onEnd()
        default: break
        }
    }

    /// A finger often lands on a button. Its press would keep the pinch from ever starting.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(
            _ recognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool { true }
    }
}
