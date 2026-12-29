//
//  PageHeader.swift
//  Staccata
//

import SwiftUI

/// The top of every tab: a large title that glides to the middle and gets small as soon as the page scrolls.
///
/// The system's large title stays in the bar until its section has scrolled away, and its buttons cannot
/// be moved. So the tabs have their own bar, of the same size, where the title and the button stay centered
/// to each other.
enum PageHeader {
    /// How far the title and the button rest below the usual place in the bar, to stay clear of the
    /// status bar. Scrolling takes up this distance first, and then the title collapses.
    static let drop: CGFloat = 0
    /// The title collapses once the page has moved this far.
    static let collapse: CGFloat = 12
    /// The size of the system's bar, and how far down its buttons are centered.
    static let barHeight: CGFloat = 54
    static let buttonCenter: CGFloat = 22
}

private struct PageHeaderModifier<Trailing: View, Pinned: View>: ViewModifier {
    let title: String
    let trailing: Trailing
    /// Stays under the bar while the page scrolls, such as the week in Schedule.
    let pinned: Pinned

    /// How far the page has moved, kept at the collapse point once the large title is gone.
    @State private var scrolled: CGFloat = 0

    private var isCollapsed: Bool { scrolled >= PageHeader.collapse }
    /// How far below the usual place the button and the pinned part are now. Pulling the page down leaves them in place.
    private var remainingDrop: CGFloat { PageHeader.drop - min(max(scrolled, 0), PageHeader.drop) }
    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                min(geometry.contentOffset.y + geometry.contentInsets.top, PageHeader.collapse)
            } action: { _, distance in
                scrolled = distance
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .safeAreaBar(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    // The space of the bar. What it shows is above the page.
                    Color.clear.frame(height: PageHeader.barHeight).allowsHitTesting(false)
                    pinned.offset(y: remainingDrop)
                }
            }
            // These sit above the scroll view, so the bar's blur never smears them.
            .overlay(alignment: .top) {
                HeaderTitle(title: title, isCollapsed: isCollapsed, scrolled: scrolled)
            }
            .overlay(alignment: .topTrailing) { button }
            // Still names this page for the back button. The bar itself would catch every tap in its strip.
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(.hidden, for: .navigationBar)
    }

    private var button: some View {
        trailing
            // Buttons in a bar do not grow with the text.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .scenePadding(.trailing)
            .offset(y: remainingDrop)
            .alignmentGuide(.top) { $0[VerticalAlignment.center] - PageHeader.buttonCenter }
    }
}

/// The title of a tab in both of its places: large at the left, and small in the middle.
private struct HeaderTitle: View {
    let title: String
    let isCollapsed: Bool
    /// How far the page has moved while the title is large.
    let scrolled: CGFloat
    @State private var large = CGSize.zero
    @State private var small = CGSize.zero
    @State private var width: CGFloat = 0
    @AccessibilityFocusState private var isFocused: Bool
    @Environment(AppModel.self) private var app: AppModel?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Text(title)
                .font(.largeTitle.bold())
                // The bar has a fixed height, so the title stops growing like the system's does.
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .fixedSize()
                .onGeometryChange(for: CGSize.self) { $0.size } action: { large = $0 }
                .modifier(TitleMorph(part: .large, progress: progress, large: large, small: small, width: width, moves: !reduceMotion))
            Text(title)
                .font(.headline)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .fixedSize()
                .onGeometryChange(for: CGSize.self) { $0.size } action: { small = $0 }
                .modifier(TitleMorph(part: .small, progress: progress, large: large, small: small, width: width, moves: !reduceMotion))
        }
        .foregroundStyle(Color(.ink))
        .lineLimit(1)
        .animation(
            reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.86), value: isCollapsed
        )
        .frame(maxWidth: .infinity)
        .frame(height: PageHeader.buttonCenter * 2)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        // Follows the finger until it sets off, also when the page is pulled down.
        .offset(y: isCollapsed ? 0 : -scrolled)
        .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86), value: isCollapsed)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityAddTraits(.isHeader)
        .accessibilityFocused($isFocused)
        .onChange(of: app?.shell.titleFocuses) { isFocused = true }
    }

    private var progress: CGFloat { isCollapsed ? 1 : 0 }
}

/// Puts the large and the small title on top of each other at every moment, in the same place and equally wide.
/// Halfway one takes over from the other, so they look like one title that changes its size.
private struct TitleMorph: ViewModifier, Animatable {
    enum Part { case large, small }

    let part: Part
    /// 0 is large at the left, 1 is small in the middle.
    var progress: CGFloat
    let large: CGSize
    let small: CGSize
    let width: CGFloat
    /// Off with Reduce Motion. Then each stays in its own place and they only fade.
    let moves: Bool

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    /// The room for the button at the right.
    private static let trailing: CGFloat = 76

    func body(content: Content) -> some View {
        let isLarge = part == .large
        // A long title in a large text size gets smaller instead of running under the button.
        let fit = large.width > 0 ? min(1, max(0, width - Theme.textMargin - Self.trailing) / large.width) : 1
        let step = moves ? progress : isLarge ? 0 : 1
        let shown = large.width * fit + (small.width - large.width * fit) * step
        let own = isLarge ? large.width : small.width
        // From the middle of the bar, which is where both end up.
        let start = Theme.textMargin + large.width * fit / 2 - width / 2
        content
            .scaleEffect(own > 0 ? shown / own : 1)
            .offset(x: start * (1 - step))
            .opacity(own > 0 && width > 0 ? opacity : 0)
    }

    private var opacity: CGFloat {
        guard moves else { return part == .large ? 1 - progress : progress }
        // The one below stays solid while the other fades over it, so the title never looks washed out.
        let small = min(1, max(0, (progress - 0.45) / 0.2))
        return part == .small ? small : min(1, max(0, (0.85 - progress) / 0.2))
    }
}

extension View {
    /// Apply to a tab's scroll view, in place of a navigation title. The trailing button brings its own glass.
    func pageHeader(
        _ title: String,
        @ViewBuilder trailing: () -> some View
    ) -> some View {
        modifier(PageHeaderModifier(title: title, trailing: trailing(), pinned: EmptyView()))
    }

    /// With a part that stays under the bar while the page scrolls.
    func pageHeader(
        _ title: String,
        @ViewBuilder trailing: () -> some View,
        @ViewBuilder pinned: () -> some View
    ) -> some View {
        modifier(PageHeaderModifier(title: title, trailing: trailing(), pinned: pinned()))
    }

    /// The glass of a bar button, 44 pt high like the system's.
    func headerGlass(in shape: some Shape = Circle()) -> some View {
        buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: shape)
    }
}

/// The round button with your helmet that opens your profile, on Today and News.
struct ProfileButton: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Button {
            app.shell.push(.profile)
        } label: {
            ButtonHelmet(paint: app.settings.helmet)
                // At the end of the onboarding the helmet flies here.
                .opacity(app.shell.isHelmetFlying ? 0 : 1)
                .contentShape(Circle())
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { app.shell.profileButton = $0 }
        }
        .headerGlass()
        .accessibilityLabel("Your profile")
    }
}
