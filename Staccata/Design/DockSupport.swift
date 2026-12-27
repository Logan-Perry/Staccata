import Observation
import SwiftUI

@Observable
final class TodayScroll {
    private(set) var y: CGFloat = 0
    private(set) var isAtRest = true
    func update(_ newY: CGFloat) { y = newY; if isAtRest != (newY < 8) { isAtRest = newY < 8 } }
}
/// Puts the track where `HeroDock` says. Its own modifier, so the track itself is not rebuilt on every frame.
struct HeroPlacement: ViewModifier {
    let dock: HeroDock
    let scroll: TodayScroll
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let y = scroll.y
        let isParked = y > dock.end - 32
        let place = reduceMotion ? still(isParked: isParked, y: y) : dock.track(at: y)
        content
            .scaleEffect(place.scale)
            // The page's space starts below the safe area, the dock's at the top of the screen.
            .position(x: place.center.x, y: place.center.y - dock.safeTop)
            .opacity(reduceMotion ? opacity(at: y) : 1)
            // A track that scrolls away goes under the bar.
            .zIndex(reduceMotion && !isParked ? 0 : 2)
    }

    /// With Reduce Motion the track either scrolls with the page or sits in the bar.
    private func still(isParked: Bool, y: CGFloat) -> HeroDock.Placement {
        if isParked { return HeroDock.Placement(center: dock.dockCenter, scale: dock.dockScale) }
        let rest = dock.trackTop + dock.trackSize.height / 2
        return HeroDock.Placement(center: CGPoint(x: dock.centerX, y: rest - y), scale: 1)
    }

    /// Fades out between 340 and 400, and in between 400 and 440, on a page that parks at 432.
    private func opacity(at y: CGFloat) -> CGFloat {
        let turn = dock.end - 32
        return min(1, max(0, y < turn ? (turn - y) / 60 : (y - turn) / 40))
    }
}

/// The old race fades out while the new one fades in and slides in from the right.
private struct RaceSwitch: Transition {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .offset(x: phase == .willAppear && !reduceMotion ? 12 : 0)
    }
}

extension AnyTransition {
    static var raceSwitch: AnyTransition { AnyTransition(RaceSwitch()) }
}


extension HeroPicture {
    init(path: [CGPoint], picture size: CGSize) {
        let xs = path.map { $0.x * size.width }, ys = path.map { $0.y * size.height }
        picture = size
        if let left = xs.min(), let right = xs.max(), let top = ys.min(), let bottom = ys.max() {
            box = CGRect(x: left, y: top, width: right - left, height: bottom - top).insetBy(dx: -12, dy: -12)
        } else {
            box = CGRect(origin: .zero, size: size)
        }
    }
}
