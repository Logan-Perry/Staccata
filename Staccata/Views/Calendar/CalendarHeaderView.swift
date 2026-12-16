//
//  CalendarHeaderView.swift
//  Staccata
//

import SwiftUI

/// Month title with a chevron, plus a capsule with the week/month switcher and the profile button.
struct CalendarHeaderView: View {
    private typealias M = CalendarMetrics

    let title: String
    /// Used for the VoiceOver hint while the month picker is open.
    var isMonthPickerPresented = false
    var viewMode: CalendarViewMode = .month
    let onTitleTapped: () -> Void
    var onSelectViewMode: (CalendarViewMode) -> Void = { _ in }
    let onAction: (CalendarToolbarAction) -> Void

    @Namespace private var modeHighlight

    var body: some View {
        HStack {
            Button(action: onTitleTapped) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title)
                        .font(.system(size: M.titleFontSize, weight: .bold))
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

            HStack(spacing: 4) {
                modeButton(.week, systemImage: "rectangle.split.3x1", label: "Week")
                modeButton(.month, systemImage: "square.grid.4x3.fill", label: "Month")
                toolbarButton(systemImage: "person.fill", label: "Profile", action: .profile)
            }
            .font(.title3.weight(.medium))
            .foregroundStyle(.primary)
            .buttonStyle(.plain)
            .padding(.horizontal, 8)
            .glassEffect(.regular.interactive(), in: .capsule)
        }
        .padding(.horizontal, M.headerHorizontalPadding)
        .frame(height: M.headerHeight)
    }

    /// One side of the week/month switcher. The selected one sits on a highlight that slides between them.
    private func modeButton(_ mode: CalendarViewMode, systemImage: String, label: String) -> some View {
        let isSelected = viewMode == mode
        return Button {
            withAnimation(.smooth(duration: 0.3)) {
                onSelectViewMode(mode)
            }
        } label: {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(isSelected ? CalendarStyle.accent : Color.primary)
                .frame(width: 44, height: 44)
                .background {
                    if isSelected {
                        Circle()
                            .fill(Color.primary.opacity(0.1))
                            .padding(4)
                            .matchedGeometryEffect(id: "modeHighlight", in: modeHighlight)
                    }
                }
                .contentShape(.rect)
        }
        .accessibilityLabel("\(label) view")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
    @Previewable @State var mode = CalendarViewMode.month
    CalendarHeaderView(
        title: "December",
        viewMode: mode,
        onTitleTapped: {},
        onSelectViewMode: { mode = $0 },
        onAction: { _ in }
    )
}
