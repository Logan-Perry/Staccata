//
//  TabBarScrolling.swift
//  Staccata
//

import SwiftUI
import UIKit

/// Brings the tab bar back to full size when a page is scrolled up to its top.
///
/// The system only expands the bar after a firm swipe, so a slow scroll to the top leaves it small.
/// Everything else is left to the system, and shrinking always stays on: a flick that starts while it is
/// off would leave the live bar on top of the full tab bar.
///
/// The system also decides once per swipe whether to shrink. So the bar never opens under a finger, which
/// could still turn around, but right when it lifts, or while the page coasts to its top.
private struct TabBarExpandsAtTop: ViewModifier {
    @State private var isNearTop = true
    @State private var isDragging = false
    @Environment(AppModel.self) private var app


    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top < TabBarOpener.nearTop
            } action: { _, isNear in
                isNearTop = isNear
                openIfNeeded()
            }
            .onScrollPhaseChange { old, new, context in
                isDragging = new == .interacting || new == .tracking
                // A flick that starts at the top is on its way down when the finger lifts, and the bar just got small
                // for it. If the page stops near the top after all, the bar opens then.
                let goesDown = new == .decelerating && (context.velocity?.dy ?? 0) > 0
                if old == .interacting && !goesDown || new == .idle { openIfNeeded() }
            }
            // A page can take the place of one that was scrolled down, such as the month in Schedule.
            .onAppear {
                isDragging = false
                openIfNeeded()
            }
    }

    private func openIfNeeded() {
        guard isNearTop, !isDragging, app.showsLiveBar, app.shell.isTabBarSmall else { return }
        TabBarOpener.open()
    }
}

/// Changes the tab bar through UIKit, where the change can be animated.
enum TabBarOpener {
    /// Far enough from the top that the bar is back before the page stops.
    static let nearTop: CGFloat = 80
    /// How far a page scrolls down before the system lets the bar get small.
    static let shrinkDistance: CGFloat = 64

    /// Changing the direction the bar shrinks in opens it with the system's own animation. The usual
    /// direction goes back right after, so the next swipe shrinks it again.
    static func open() {
        guard let controller = tabBarController else { return }
        controller.tabBarMinimizeBehavior = .onScrollUp
        Task { controller.tabBarMinimizeBehavior = .onScrollDown }
    }

    private static var tabBarController: UITabBarController? {
        let windows = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }
        return windows.lazy.compactMap { find(in: $0.rootViewController) }.first
    }

    private static func find(in controller: UIViewController?) -> UITabBarController? {
        guard let controller else { return nil }
        if let tabs = controller as? UITabBarController { return tabs }
        return controller.children.lazy.compactMap { find(in: $0) }.first
    }
}

extension View {
    /// Apply to the main scroll view of every page that can show the live bar.
    func tabBarExpandsAtTop() -> some View {
        modifier(TabBarExpandsAtTop())
    }
}
