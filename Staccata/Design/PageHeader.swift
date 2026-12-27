//
//  PageHeader.swift
//  Staccata
//

import SwiftUI

/// The top of every tab: a large title that gives way to a small centered one as soon as the page scrolls.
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
    let subtitle: String?
    let trailing: Trailing
    /// Stays under the bar while the page scrolls, such as the week in Schedule.
    let pinned: Pinned

    /// How far the page has moved, kept at the collapse point once the large title is gone.
    @State private var scrolled: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isCollapsed: Bool { scrolled >= PageHeader.collapse }
    /// How far below the usual place the button and the pinned part are now. Pulling the page down leaves them in place.
    private var remainingDrop: CGFloat { PageHeader.drop - min(max(scrolled, 0), PageHeader.drop) }
    /// The space above the capitals makes two lines together look lower than they are.
    private var opticalLift: CGFloat { subtitle == nil ? 0 : 2.5 }

    private var animation: Animation {
        reduceMotion ? .easeInOut(duration: 0.15) : .spring(response: 0.3, dampingFraction: 0.86)
    }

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
                    smallTitle
                        .frame(maxWidth: .infinity)
                        // The button's row is a little higher than the middle of the bar.
                        .frame(height: PageHeader.buttonCenter * 2)
                        .frame(height: PageHeader.barHeight, alignment: .top)
                    pinned.offset(y: remainingDrop)
                }
            }
            // These sit above the scroll view, so the bar's blur never smears them.
            .overlay(alignment: .topLeading) { largeTitle }
            .overlay(alignment: .topTrailing) { button }
            // Still names this page for the back button. The bar itself would catch every tap in its strip.
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarVisibility(.hidden, for: .navigationBar)
    }

    private var largeTitle: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.largeTitle.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
            }
        }
        .lineLimit(1)
        // The bar has a fixed height, so the title stops growing like the system's does.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.leading, Theme.textMargin)
        .scaleEffect(isCollapsed && !reduceMotion ? 0.85 : 1, anchor: .topLeading)
        .blur(radius: isCollapsed && !reduceMotion ? 6 : 0)
        .opacity(isCollapsed ? 0 : 1)
        .animation(animation, value: isCollapsed)
        // Follows the finger, also when the page is pulled down.
        .offset(y: -scrolled)
        // Centers the title, with its second line, on the button at any text size.
        .alignmentGuide(.top) {
            $0[VerticalAlignment.center] - PageHeader.buttonCenter + opticalLift - PageHeader.drop
        }
        .allowsHitTesting(false)
        .accessibilityHidden(isCollapsed)
    }

    private var button: some View {
        trailing
            // Buttons in a bar do not grow with the text.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .scenePadding(.trailing)
            .offset(y: remainingDrop)
            .alignmentGuide(.top) { $0[VerticalAlignment.center] - PageHeader.buttonCenter }
    }

    private var smallTitle: some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(Color(.ink))
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .scaleEffect(isCollapsed || reduceMotion ? 1 : 0.85)
            .offset(y: isCollapsed || reduceMotion ? 0 : 10)
            .opacity(isCollapsed ? 1 : 0)
            .animation(animation, value: isCollapsed)
            .accessibilityHidden(!isCollapsed)
    }
}

extension View {
    /// Apply to a tab's scroll view, in place of a navigation title. The trailing button brings its own glass.
    /// A page without a subtitle or a pinned part needs `PageHeader.drop` of extra space at its top.
    func pageHeader(
        _ title: String,
        subtitle: String? = nil,
        @ViewBuilder trailing: () -> some View
    ) -> some View {
        modifier(PageHeaderModifier(title: title, subtitle: subtitle, trailing: trailing(), pinned: EmptyView()))
    }

    /// With a part that stays under the bar while the page scrolls.
    func pageHeader(
        _ title: String,
        @ViewBuilder trailing: () -> some View,
        @ViewBuilder pinned: () -> some View
    ) -> some View {
        modifier(PageHeaderModifier(title: title, subtitle: nil, trailing: trailing(), pinned: pinned()))
    }

    /// The glass of a bar button, 44 pt high like the system's.
    func headerGlass(in shape: some Shape = Circle()) -> some View {
        buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: shape)
    }
}

/// The round button that opens Settings, on Today and News.
struct ProfileButton: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Button {
            app.shell.showsSettings = true
        } label: {
            Text(app.settings.initial)
                .font(.headline)
                .foregroundStyle(Color(.ink))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .headerGlass()
        .accessibilityLabel("Your profile and settings")
    }
}
