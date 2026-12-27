//
//  DockedHero.swift
//  Staccata
//

import SwiftUI

/// The big picture of a pushed page, and the small bar next to the back button that it parks in. Goes in an
/// overlay on top of the page's scroll view. Touches on the picture go through to the page.
struct DockedHero<Picture: View>: View {
    let dock: HeroDock
    let scroll: TodayScroll
    /// The width of the content.
    let width: CGFloat
    /// The space that the buttons at the right take up.
    let trailing: CGFloat
    let id: String
    let title: String
    let detail: String
    var showsBar = true
    let onTap: () -> Void
    @ViewBuilder let picture: Picture

    /// The bar starts to the right of the back button.
    private var leading: CGFloat { 68 }

    var body: some View {
        ZStack(alignment: .topLeading) {
            if showsBar {
                DockBar(
                    id: id, title: title, detail: detail, hint: "Scrolls to the top",
                    dock: dock, scroll: scroll, maxWidth: width - leading - trailing, makesRoom: false, action: onTap
                )
                .padding(.leading, leading)
                .zIndex(1)
            }
            picture
                .modifier(HeroPlacement(dock: dock, scroll: scroll))
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .frame(width: width)
        // An overlay starts below the system's bar, but the picture and the small bar go in it.
        .offset(y: -PageHeader.barHeight)
    }
}

extension HeroDock {
    /// For a page under the system's bar: a title, the picture, and then the text.
    /// - Parameters:
    ///   - safeTop: The top safe area, with the system's bar.
    ///   - pictureSpaceTop: Where the title ends, below the bar.
    ///   - middle: From there down to the middle of the picture.
    ///   - textTop: From there down to where the picture has to stay clear of the text.
    static func pushedPage(
        safeTop: CGFloat, width: CGFloat, size: CGSize, pictureSpaceTop: CGFloat, middle: CGFloat, textTop: CGFloat
    ) -> HeroDock {
        let top = safeTop + pictureSpaceTop
        var dock = HeroDock(
            safeTop: safeTop - PageHeader.barHeight, centerX: width / 2, trackSize: size,
            trackTop: top + middle - size.height / 2, timelineTop: top + textTop,
            // The back button is in front of the bar.
            rowsTop: 0, dockX: 99
        )
        dock.barStart = dock.end - 93
        return dock
    }
}
