//
//  SegmentBar.swift
//  Staccata
//

import SwiftUI

/// A segmented control in the warm colors of the cards. The system's own is a cool gray that cannot be changed.
/// Tap a segment, or drag along the bar.
struct SegmentBar<Value: Hashable>: View {
    let segments: [(value: Value, title: String)]
    @Binding var selection: Value

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    private static var inset: CGFloat { 3 }

    private var selectedIndex: Int { segments.firstIndex { $0.value == selection } ?? 0 }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(segments, id: \.value) { segment in
                let isSelected = segment.value == selection
                // Not a button, because that would take the selection back at the end of a drag.
                Text(segment.title)
                    .font(.subheadline.weight(isSelected ? .semibold : .medium))
                    .foregroundStyle(Color(.ink))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { selection = segment.value }
                    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            }
        }
        // The bar has a fixed height, like the system's.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background {
            GeometryReader { proxy in
                let width = proxy.size.width / CGFloat(max(segments.count, 1))
                Capsule()
                    .fill(Color(.segmentSelected))
                    .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.08), radius: 4, y: 2)
                    .frame(width: width)
                    .offset(x: width * CGFloat(selectedIndex))
                    .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.82), value: selectedIndex)
            }
        }
        .padding(Self.inset)
        .frame(height: 44)
        .background(Color(.segmentTrack), in: .capsule)
        .overlay {
            if colorScheme == .dark { Capsule().strokeBorder(.white.opacity(0.06), lineWidth: 0.5) }
        }
        .modifier(DragToSelect(count: segments.count) { selection = segments[$0].value })
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement(children: .contain)
    }
}

/// Selects the segment under the finger.
private struct DragToSelect: ViewModifier {
    let count: Int
    let select: (Int) -> Void
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .gesture(HorizontalPan(onMove: { location in
                guard width > 0, count > 0 else { return }
                select(min(max(Int(location.x / width * CGFloat(count)), 0), count - 1))
            }))
    }
}

#Preview("Bar, light") { SegmentBarSample() }
#Preview("Bar, dark") { SegmentBarSample().preferredColorScheme(.dark) }

private struct SegmentBarSample: View {
    @State private var selection = 0

    var body: some View {
        SegmentBar(segments: [(0, "Order"), (1, "Strategy"), (2, "Updates")], selection: $selection)
            .padding()
            .frame(maxHeight: .infinity)
            .background(Color(.appBackground))
    }
}
