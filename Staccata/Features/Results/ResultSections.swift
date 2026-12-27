//
//  ResultSections.swift
//  Staccata
//

import SwiftUI

// MARK: - How he won

struct ResultReasons: View {
    let reasons: [Reason]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(reasons, id: \.self) { reason in
                if reason != reasons.first { Hairline() }
                VStack(alignment: .leading, spacing: 3) {
                    Text(reason.title)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Color(.ink))
                    Text(reason.detail)
                        .font(.subheadline)
                        .foregroundStyle(Color(.inkSecondary))
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 11)
                .padding(.bottom, 12)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }
}

// MARK: - Leaderboard

/// The first three, and everyone else after a tap.
struct Leaderboard: View {
    let result: RaceResult
    /// Called inside the closing animation.
    let onClose: () -> Void
    @State private var isOpen = false
    @AccessibilityFocusState private var focused: Int?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Only when it is known for everyone, so the list never looks patchy.
    private var showsQualifying: Bool { result.finishers.allSatisfy { $0.qualified != nil } }
    private var showsPoints: Bool { result.finishers.contains { $0.points != nil } }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                ForEach(result.finishers.prefix(3)) { row($0) }
            }
            .padding(.horizontal, Theme.textMargin)
            others
                // As high as the rows when open, so they slide out from under third place.
                .frame(height: isOpen ? nil : 0, alignment: .top)
                .clipped()
                .animation(reduceMotion ? .easeOut(duration: 0.2) : nil) {
                    $0.opacity(isOpen || !reduceMotion ? 1 : 0)
                }
                .accessibilityHidden(!isOpen)
            button
        }
        .sensoryFeedback(.selection, trigger: isOpen)
    }

    private var others: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(result.finishers.dropFirst(3)) { finisher in
                row(finisher).accessibilityFocused($focused, equals: finisher.position)
            }
            if !result.retired.isEmpty {
                Text("Did not finish")
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                    .padding(.top, 22)
                    .padding(.bottom, 4)
                    .accessibilityAddTraits(.isHeader)
                ForEach(result.retired) { row($0) }
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }

    private var button: some View {
        Button(action: toggle) {
            HStack(spacing: 8) {
                // Both texts, so they fade in place while the button moves.
                ZStack {
                    buttonText(result.showAllLabel, isShown: !isOpen)
                    buttonText("Show Less", isShown: isOpen)
                }
                Image(systemName: "chevron.down")
                    .font(.subheadline.weight(.semibold))
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
            }
            .font(.body)
            .foregroundStyle(Color(.brandAccent))
            .frame(maxWidth: .infinity, minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.textMargin)
        .accessibilityLabel(result.showAllLabel)
        .accessibilityValue(isOpen ? "Open" : "Closed")
    }

    /// Takes up no width while it is not shown, so the chevron stays close to the other text.
    @ViewBuilder
    private func buttonText(_ text: String, isShown: Bool) -> some View {
        if typeSize.isAccessibilitySize {
            if isShown { Text(text) }
        } else {
            Text(text)
                .fixedSize()
                .frame(width: isShown ? nil : 0)
                .opacity(isShown ? 1 : 0)
        }
    }

    private func toggle() {
        withAnimation(reduceMotion ? nil : .smooth(duration: 0.45)) {
            isOpen.toggle()
            if !isOpen { onClose() }
        }
        if isOpen { focused = 4 }
    }

    // MARK: Rows

    private func row(_ finisher: Finisher) -> some View {
        let team = finisher.qualified.flatMap { showsQualifying ? "\(finisher.team), qualified \($0.ordinal)" : nil } ?? finisher.team
        return LeaderboardRow(
            position: finisher.position, name: finisher.name, team: team,
            value: finisher.position == 1 ? result.shortWinningTime : finisher.gap,
            detail: showsPoints ? finisher.points.map { Self.pointsText($0) } : nil,
            spokenValue: spokenValue(finisher)
        )
    }

    private func row(_ retired: Retirement) -> some View {
        let laps = retired.reason == "Did not start" ? nil : retired.laps.map { $0 == 1 ? "1 lap" : "\($0) laps" }
        return LeaderboardRow(
            position: nil, name: retired.name, team: retired.team, value: retired.reason, detail: laps, spokenValue: retired.reason
        )
    }

    private func spokenValue(_ finisher: Finisher) -> String? {
        if finisher.position == 1 { return result.shortWinningTime }
        if let gap = finisher.gapSeconds { return "plus \(GapText.spoken(gap))" }
        return finisher.gapText.map { $0.replacingOccurrences(of: "+", with: "plus ") }
    }

    private static func pointsText(_ points: Int) -> String {
        switch points {
        case 0: "No points"
        case 1: "1 point"
        default: "\(points) points"
        }
    }
}

private struct LeaderboardRow: View {
    /// `nil` for cars that did not finish.
    let position: Int?
    let name: String
    let team: String
    let value: String?
    let detail: String?
    let spokenValue: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    private var spokenText: String {
        [position.map { "Position \($0)" }, name, team, spokenValue, detail].compactMap(\.self).joined(separator: ", ")
    }

    var body: some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 10) {
            // Without a position the space stays, so the names line up.
            PositionBall(position: position ?? 1).opacity(position == nil ? 0 : 1)
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 0) {
                    names
                    values
                }
            } else {
                VStack(alignment: .leading, spacing: 0) { names }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 0) { values }
                    .layoutPriority(1)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
        .overlay(alignment: .bottom) { Hairline() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenText)
    }

    @ViewBuilder
    private var names: some View {
        Text(name)
            .font(.title3.weight(.semibold))
            .foregroundStyle(Color(.ink))
        Text(team)
            .font(.subheadline)
            .foregroundStyle(Color(.inkSecondary))
    }

    @ViewBuilder
    private var values: some View {
        if let value {
            Text(value)
                .font(.headline)
                .monospacedDigit()
                .foregroundStyle(Color(.ink))
        }
        if let detail {
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
        }
    }
}

private extension Int {
    /// "1st", "2nd", "3rd" or "11th".
    var ordinal: String {
        let isTeen = (11...13).contains(self % 100)
        let ending = isTeen ? "th" : [1: "st", 2: "nd", 3: "rd"][self % 10] ?? "th"
        return "\(self)\(ending)"
    }
}

// MARK: - At a glance

struct ResultFacts: View {
    let facts: [ResultFact]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Not a lazy grid, which would jump to its new place while the leaderboard closes.
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        Grid(alignment: .topLeading, horizontalSpacing: 16, verticalSpacing: 18) {
            ForEach(Array(stride(from: 0, to: facts.count, by: columns)), id: \.self) { start in
                GridRow {
                    ForEach(facts[start..<min(start + columns, facts.count)], id: \.self) { cell($0) }
                }
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }

    private func cell(_ fact: ResultFact) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(fact.label)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
            Text(fact.value)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color(.ink))
            Text(fact.detail)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - How it happened

struct ResultStory: View {
    let moments: [StoryMoment]
    @ScaledMetric(relativeTo: .subheadline) private var whenWidth = 68.0
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(moments, id: \.self) { moment in
                if moment != moments.first { Hairline() }
                row(moment)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 12)
                    .padding(.bottom, 13)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(moment.when). \(moment.title). \(moment.detail)")
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }

    @ViewBuilder
    private func row(_ moment: StoryMoment) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) {
                when(moment)
                what(moment)
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                when(moment)
                    // Never touches the title.
                    .padding(.trailing, 4)
                    .frame(width: whenWidth, alignment: .leading)
                what(moment)
            }
        }
    }

    private func when(_ moment: StoryMoment) -> some View {
        Text(moment.when)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color(.inkSecondary))
    }

    private func what(_ moment: StoryMoment) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(moment.title)
                .font(.headline)
                .foregroundStyle(Color(.ink))
            Text(moment.detail)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
        }
    }
}

// MARK: - Points after the race

struct ResultPoints: View {
    let series: Series
    let rows: [PointsRow]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(rows, id: \.self) { row in
                VStack(spacing: 0) {
                    SplitRow(alignment: .firstTextBaseline) {
                        Text(row.name)
                    } trailing: {
                        Text("\(row.points)").monospacedDigit()
                    }
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                    .frame(minHeight: 24)
                    .padding(.top, 6)
                    ShareBar(series: series, share: share(of: row), middle: 20, height: 40)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(row.name), \(row.points) points")
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }

    private func share(of row: PointsRow) -> Double {
        guard let most = rows.map(\.points).max(), most > 0 else { return 0 }
        return Double(row.points) / Double(most)
    }
}
