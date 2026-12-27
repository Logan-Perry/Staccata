//
//  LiveBarMotion.swift
//  Staccata
//

import Observation
import SwiftUI
import UIKit

/// Lets the live bar rise out of the tab bar, and sink back into it.
///
/// The system only cuts between with and without the bar, or fades it over the page. So the bar is put in
/// first and then moves to its place, and it is only taken out once it has gone. All of it are animations on
/// top of the real place, which never changes: the system's own layout stays right at every moment.
@Observable
final class LiveBarMotion {
    /// Whether the tab bar has the live bar now. Stays on while it sinks away.
    private(set) var isShown = false

    @ObservationIgnored private var isWanted = false
    /// The view with the bar's glass.
    @ObservationIgnored private weak var bar: UIView?
    private static let key = "live-bar"
    /// How long the tab bar takes to look open.
    private static let openTime = 0.3

    func set(_ isWanted: Bool, animated: Bool, isInline: Bool) {
        self.isWanted = isWanted
        if isWanted {
            // Coming back while it still sinks away. Otherwise it comes in as soon as it has its place.
            if isShown, let bar { rise(bar) } else { isShown = true }
        } else if isShown {
            if !animated || bar == nil { remove() } else if isInline { openThenSink() } else { sink() }
        }
    }

    /// The bar has just got its place in the tab bar, and is not on the screen yet.
    fileprivate func enter(_ bar: UIView) {
        self.bar = bar
        rise(bar)
    }

    /// Beside a small tab bar there is nothing to sink into, and taking the bar out would make the tab bar jump
    /// to its full size. So the tab bar unfolds first, which carries the live bar up, and takes it in on the way.
    private func openThenSink() {
        TabBarOpener.open()
        Task {
            try? await Task.sleep(for: .seconds(Self.openTime))
            if !isWanted, isShown { sink() }
        }
    }

    private func remove() {
        bar?.layer.removeAnimation(forKey: Self.key)
        isShown = false
    }

    // MARK: Animations

    /// Where the bar comes from: lower, smaller, and out of sight.
    private func hidden(_ bar: UIView) -> CATransform3D {
        guard !UIAccessibility.isReduceMotionEnabled else { return CATransform3DIdentity }
        // Beside a small tab bar it grows in its own place, because there is only the edge of the screen below it.
        if let bars = bar.superview, bar.bounds.width < bars.bounds.width * 0.7 { return CATransform3DMakeScale(0.7, 0.7, 1) }
        return CATransform3DScale(CATransform3DMakeTranslation(0, bar.bounds.height * 0.75, 0), 0.84, 0.84, 1)
    }

    private func rise(_ bar: UIView) {
        let now = current(bar)
        let move = CASpringAnimation(perceptualDuration: 0.5, bounce: 0.22)
        move.keyPath = "transform"
        move.fromValue = now?.transform ?? hidden(bar)
        move.toValue = CATransform3DIdentity
        move.duration = move.settlingDuration

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = now?.opacity ?? 0
        fade.toValue = 1
        fade.duration = 0.22
        fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
        // The move takes longer, and the bar has to stay visible until it ends.
        fade.fillMode = .forwards

        let group = CAAnimationGroup()
        group.animations = [move, fade]
        group.duration = move.duration
        bar.layer.add(group, forKey: Self.key)
    }

    private func sink() {
        guard let bar else { return remove() }
        let now = current(bar)
        let move = CABasicAnimation(keyPath: "transform")
        move.fromValue = now?.transform ?? CATransform3DIdentity
        move.toValue = hidden(bar)
        move.duration = 0.3
        // Sets off gently and gathers speed, like something that drops away.
        move.timingFunction = CAMediaTimingFunction(controlPoints: 0.45, 0, 0.75, 0.6)

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = now?.opacity ?? 1
        fade.toValue = 0
        // Stays solid at first, so it is seen to move and does not turn into a ghost over the page.
        fade.beginTime = 0.1
        fade.duration = 0.2
        fade.fillMode = .both

        let group = CAAnimationGroup()
        group.animations = [move, fade]
        group.duration = 0.3
        // Stays gone until the bar is really taken out.
        group.fillMode = .forwards
        group.isRemovedOnCompletion = false
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self] in
            // Also called when the bar comes back halfway.
            guard let self, !isWanted, isShown else { return }
            isShown = false
        }
        bar.layer.add(group, forKey: Self.key)
        CATransaction.commit()
    }

    /// Where the bar is on the screen while it moves, so a new animation goes on from there.
    private func current(_ bar: UIView) -> (transform: CATransform3D, opacity: Float)? {
        guard bar.layer.animation(forKey: Self.key) != nil, let shown = bar.layer.presentation() else { return nil }
        return (shown.transform, shown.opacity)
    }
}

/// Sits behind the live bar and finds the view that carries its glass.
struct LiveBarAnchor: UIViewRepresentable {
    let motion: LiveBarMotion

    func makeUIView(context: Context) -> Anchor { Anchor(motion: motion) }
    func updateUIView(_ view: Anchor, context: Context) {}

    final class Anchor: UIView {
        private let motion: LiveBarMotion
        private var hasEntered = false

        init(motion: LiveBarMotion) {
            self.motion = motion
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            if window == nil { hasEntered = false }
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard !hasEntered, window != nil, bounds.width > 0 else { return }
            hasEntered = true
            // The outermost view that is as large as the bar.
            var bar: UIView = self
            while let next = bar.superview, next.bounds.size == bounds.size { bar = next }
            motion.enter(bar)
        }
    }
}
