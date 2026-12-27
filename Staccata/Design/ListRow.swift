//
//  ListRow.swift
//  Staccata
//

import SwiftUI

/// The one row for leaderboards, races and facts. A small thing at the left, a name, and a value at the right.
/// With a second line on either side it gets higher, and the value as strong as the name. Every row in a list
/// looks the same, whatever its position.
struct ListRow<Leading: View>: View {
    let name: String
    var detail: String?
    /// Follows the second line, for cars.
    var tyre: Tyre?
    var value: String?
    var valueDetail: String?
    /// Only for a value that can be tapped.
    var valueColor: Color?
    /// The line between this row and the one above it. Off for the first row.
    let showsLine: Bool
    /// Blurs the row, with other words under the blur. So not even the length of a name gives it away.
    var isHidden = false
    /// What VoiceOver says, when that is more than the texts in the row. Has to leave out the name while it is hidden.
    var spoken: String?
    @ViewBuilder let leading: Leading

    @ScaledMetric(relativeTo: .headline) private var columnScale = 1.0
    @Environment(\.dynamicTypeSize) private var typeSize

    private var hasLeading: Bool { Leading.self != EmptyView.self }
    private var hasSecondLine: Bool { detail != nil || valueDetail != nil }
    /// The hairline starts here too, so it lines up with the name.
    /// It stops growing at some point, because names need the space more than numbers do.
    private var column: CGFloat { hasLeading ? (hasSecondLine ? 42 : 40) * min(columnScale, 1.65) : 0 }

    private var spokenText: String {
        if let spoken { return spoken }
        return [name, detail, tyre.map { "on \($0.name) tires" }, value, valueDetail]
            .compactMap(\.self).joined(separator: ", ")
    }

    var body: some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 0) {
            leading
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .frame(width: column, alignment: .leading)
            SplitRow {
                VStack(alignment: .leading, spacing: 1) {
                    Text(isHidden ? "Hidden" : name)
                        .font(.headline)
                        .foregroundStyle(Color(.ink))
                    if detail != nil || tyre != nil { secondLine }
                }
            } trailing: {
                values.layoutPriority(1)
            }
            .multilineTextAlignment(.leading)
            .blur(radius: isHidden ? 7 : 0)
        }
        .padding(.vertical, typeSize.isAccessibilitySize ? 10 : 4)
        .frame(maxWidth: .infinity, minHeight: hasSecondLine ? 62 : 44, alignment: .leading)
        .overlay(alignment: .top) {
            if showsLine { Hairline().padding(.leading, column) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isHidden ? spoken ?? "Hidden" : spokenText)
    }

    private var secondLine: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 7) { detailAndTyre }
            VStack(alignment: .leading, spacing: 4) { detailAndTyre }
        }
    }

    private var detailAndTyre: some View {
        Group {
            if let detail {
                Text(isHidden ? "Hidden team" : detail)
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
            }
            if let tyre, !isHidden { TyreBadge(tyre: tyre) }
        }
    }

    private var values: some View {
        VStack(alignment: typeSize.isAccessibilitySize ? .leading : .trailing, spacing: 1) {
            if let value {
                Text(isHidden ? "Hidden" : value)
                    .font(hasSecondLine ? .headline : .body)
                    .monospacedDigit()
                    .foregroundStyle(valueColor ?? (hasSecondLine ? Color(.ink) : Color(.inkSecondary)))
            }
            if let valueDetail {
                Text(isHidden ? "Hidden" : valueDetail)
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
            }
        }
    }
}

extension ListRow where Leading == EmptyView {
    /// A row without anything at its left. The hairline starts at the edge then, like the name.
    init(
        name: String, detail: String? = nil, value: String? = nil, valueDetail: String? = nil,
        showsLine: Bool, spoken: String? = nil
    ) {
        self.init(
            name: name, detail: detail, value: value, valueDetail: valueDetail, showsLine: showsLine, spoken: spoken
        ) { EmptyView() }
    }
}

#Preview("Rows, light") { ListRowSamples() }
#Preview("Rows, dark") { ListRowSamples().preferredColorScheme(.dark) }
#Preview("Largest text") { ScrollView { ListRowSamples() }.dynamicTypeSize(.accessibility5) }

private struct ListRowSamples: View {
    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 0) {
                ListRow(name: "Russell", value: "Leader", showsLine: false) { PositionBall(position: 1) }
                ListRow(name: "Antonelli", value: "+2.1s", showsLine: true) { PositionBall(position: 2) }
                ListRow(name: "Hamilton", value: "+5.8s", showsLine: true, isHidden: true) { PositionBall(position: 3) }
            }
            .padding(20)
            .cardBackground(radius: 34)
            VStack(spacing: 0) {
                ListRow(name: "Russell", detail: "Mercedes", tyre: .hard, value: "Leader", valueDetail: "In control", showsLine: false) {
                    PositionBall(position: 1)
                }
                ListRow(name: "Antonelli", detail: "Mercedes", tyre: .hard, value: "+2.1s", showsLine: true) {
                    PositionBall(position: 2)
                }
            }
            .padding(20)
            .cardBackground(radius: 34)
        }
        .padding(16)
        .frame(maxHeight: .infinity)
        .background(Color(.appBackground))
    }
}
