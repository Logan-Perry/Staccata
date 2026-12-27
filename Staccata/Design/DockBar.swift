//
//  DockBar.swift
//  Staccata
//

import SwiftUI

/// The small glass bar that a big picture parks in while the page scrolls. `HeroDock` says when it shows.
struct DockBar: View {
    /// New text for another id fades and slides in.
    let id: String
    let title: String
    let detail: String
    let hint: String
    let dock: HeroDock
    let scroll: TodayScroll
    let maxWidth: CGFloat
    /// Whether the text moves aside for the picture, or leaves the space from the start.
    var makesRoom = true
    let action: () -> Void

    var body: some View {
        let bar = dock.bar(at: scroll.y)
        if bar.opacity > 0 {
            Button(action: action) {
                ZStack(alignment: .leading) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(.ink))
                        Text(detail)
                            .font(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(Color(.inkSecondary))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .id(id)
                    .transition(.raceSwitch)
                }
                .padding(.leading, 17 + 45 * (makesRoom ? bar.room : 1))
                .padding(.trailing, 18)
                .frame(height: 44)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: .capsule)
            .accessibilityLabel("\(title), \(detail)")
            .accessibilityHint(hint)
            .accessibilityHidden(bar.opacity < 0.5)
            // A bar does not grow with the text.
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .frame(maxWidth: maxWidth, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .scaleEffect(bar.scale)
            .offset(y: bar.offsetY)
            .opacity(bar.opacity)
            .allowsHitTesting(bar.opacity >= 0.5)
        }
    }
}
