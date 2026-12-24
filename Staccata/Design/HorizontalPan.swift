//
//  HorizontalPan.swift
//  Staccata
//

import SwiftUI
import UIKit

/// A drag that only starts when the finger moves sideways, so the page underneath can still scroll.
/// SwiftUI's own drag gesture takes vertical swipes too.
struct HorizontalPan: UIGestureRecognizerRepresentable {
    /// Called with the finger's place while it moves.
    var onMove: (CGPoint) -> Void = { _ in }
    /// Called with the distance moved when the finger lifts.
    var onEnd: (CGFloat) -> Void = { _ in }
    /// Called with the distance moved so far, for pages that follow the finger.
    var onDrag: (CGFloat) -> Void = { _ in }
    /// Called with the distance and the speed when the finger lifts, or with zeros when the drag is called off.
    var onRelease: (CGFloat, CGFloat) -> Void = { _, _ in }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.maximumNumberOfTouches = 1
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        switch recognizer.state {
        case .began, .changed:
            onMove(context.converter.localLocation)
            onDrag(recognizer.translation(in: recognizer.view).x)
        case .ended:
            let distance = recognizer.translation(in: recognizer.view).x
            onEnd(distance)
            onRelease(distance, recognizer.velocity(in: recognizer.view).x)
        case .cancelled, .failed:
            onRelease(0, 0)
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }
}
