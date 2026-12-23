//
//  TabBarScrolling.swift
//  Staccata
//

import SwiftUI
import UIKit

/// Brings the tab bar back to full size when a page is scrolled up to its top.
///
/// The system only expands the bar after a firm swipe, so a slow scroll to the top leaves it small.
/// Shrinking goes back on once the scroll has ended, because the system ignores a change made in the
/// middle of a swipe.
private struct TabBarExpandsAtTop: ViewModifier {
    @State private var isHeldOpen = false
    @State private var isAtTop = true
    @Environment(AppModel.self) private var app

    /// Far enough from the top that the bar is back before the page stops.
    private static let distance: CGFloat = 80

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top < Self.distance
            } action: { wasNearTop, isNearTop in
                isAtTop = isNearTop
                guard isNearTop, !wasNearTop, app.showsLiveBar else { return }
                isHeldOpen = true
                TabBarOpener.open()
            }
            .onScrollPhaseChange { _, phase in
                if phase == .idle { release() }
            }
            // A page can take the place of one that was scrolled down, such as the month in Schedule.
            .onAppear {
                guard isAtTop, app.showsLiveBar else { return }
                isHeldOpen = true
                TabBarOpener.open()
                release()
            }
            .onDisappear { release() }
    }

    private func release() {
        guard isHeldOpen else { return }
        isHeldOpen = false
        TabBarOpener.release(canShrink: app.showsLiveBar)
    }
}

/// Changes the tab bar through UIKit, where the change can be animated.
private enum TabBarOpener {
    private static var lock: Task<Void, Never>?

    /// Turning shrinking off makes the bar jump to full size in one frame. Changing the direction it
    /// shrinks in opens it with the system's own animation, so do that first and turn it off afterwards.
    static func open() {
        guard let controller = tabBarController else { return }
        controller.tabBarMinimizeBehavior = .onScrollUp
        lock?.cancel()
        lock = Task {
            try? await Task.sleep(for: .seconds(0.7))
            guard !Task.isCancelled else { return }
            controller.tabBarMinimizeBehavior = .never
        }
    }

    static func release(canShrink: Bool) {
        let opening = lock
        lock = Task {
            // Let the bar finish opening first.
            await opening?.value
            guard !Task.isCancelled else { return }
            tabBarController?.tabBarMinimizeBehavior = canShrink ? .onScrollDown : .never
        }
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
