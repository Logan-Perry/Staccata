//
//  CalendarHeaderView.swift
//  Staccata
//

import SwiftUI

/// Month title with a chevron, plus the profile button in a glass capsule.
struct CalendarHeaderView: View {
    private typealias M = CalendarMetrics

    let title: String
    /// Used for the VoiceOver hint while the month picker is open.
    var isMonthPickerPresented = false
    let onTitleTapped: () -> Void
    let onAction: (CalendarToolbarAction) -> Void

    var body: some View {
        HStack {
            Button(action: onTitleTapped) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.largeTitle.bold())
                        // Scales with Dynamic Type, up to the size that still fits the fixed-height header.
                        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                        .foregroundStyle(.primary)
                        .contentTransition(.opacity)
                    UpDownChevronShape(gap: M.titleChevronGap, lineWidth: M.titleChevronLineWidth)
                        .stroke(CalendarStyle.accent, style: StrokeStyle(lineWidth: M.titleChevronLineWidth, lineCap: .round, lineJoin: .round))
                        .frame(width: M.titleChevronWidth, height: 2 * M.titleChevronArmHeight + M.titleChevronGap)
                        // The lower chevron's tip is the shape's bottom edge, so it sits on the title's baseline (like Notion).
                        .alignmentGuide(.firstTextBaseline) { $0[.bottom] }
                        .accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityHint(isMonthPickerPresented ? "Closes the month picker" : "Choose a month")

            Spacer()

            toolbarButton(systemImage: "person.fill", label: "Profile", action: .profile)
                .font(.body.weight(.medium))
                .foregroundStyle(.primary)
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: .circle)
        }
        .padding(.horizontal, M.headerHorizontalPadding)
        .frame(height: M.headerHeight)
    }

    private func toolbarButton(systemImage: String, label: String, action: CalendarToolbarAction) -> some View {
        Button {
            onAction(action)
        } label: {
            Image(systemName: systemImage)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .accessibilityLabel(label)
    }
}

/// An up chevron above a down chevron (like `chevron.up.chevron.down`), with an adjustable gap between them.
/// The path is inset by half the line width so the stroked tips touch the frame's top and bottom edges.
private struct UpDownChevronShape: Shape {
    var gap: CGFloat
    var lineWidth: CGFloat

    func path(in rect: CGRect) -> Path {
        let frame = rect.insetBy(dx: lineWidth / 2, dy: lineWidth / 2)
        let armHeight = max((frame.height - gap) / 2, 0)
        var path = Path()

        // Up chevron (top).
        path.move(to: CGPoint(x: frame.minX, y: frame.minY + armHeight))
        path.addLine(to: CGPoint(x: frame.midX, y: frame.minY))
        path.addLine(to: CGPoint(x: frame.maxX, y: frame.minY + armHeight))

        // Down chevron (bottom).
        path.move(to: CGPoint(x: frame.minX, y: frame.maxY - armHeight))
        path.addLine(to: CGPoint(x: frame.midX, y: frame.maxY))
        path.addLine(to: CGPoint(x: frame.maxX, y: frame.maxY - armHeight))

        return path
    }
}

#Preview("Header", traits: .sizeThatFitsLayout) {
    CalendarHeaderView(
        title: "December",
        onTitleTapped: {},
        onAction: { _ in }
    )
}
