//
//  ResultSections.swift
//  Staccata
//

import SwiftUI

/// The first three, and everyone else after a tap, with who did not finish.
struct Leaderboard: View {
    let result: RaceResult
    @State private var isOpen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Only when it is known for everyone, so the list never looks patchy.
    private var showsStart: Bool { result.finishers.allSatisfy { $0.qualified != nil } }
    private var showsPoints: Bool { result.finishers.contains { $0.points != nil } }
    /// "All 22 drivers", from "Show All 22 Drivers".
    private var allLabel: String {
        let words = result.showAllLabel.replacingOccurrences(of: "Show ", with: "").components(separatedBy: " ")
        return words.enumerated().map { $0.offset == 0 ? $0.element : $0.element.lowercased() }.joined(separator: " ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(result.finishers.prefix(isOpen ? result.finishers.count : 3)) { row($0) }
            if isOpen, !result.retired.isEmpty {
                Text("Did not finish")
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                    .padding(.top, 22)
                    .padding(.bottom, 4)
                    .accessibilityAddTraits(.isHeader)
                ForEach(result.retired) { row($0) }
            }
            if result.finishers.count + result.retired.count > 3 {
                ShowAllButton(title: allLabel, isOpen: isOpen) {
                    withAnimation(reduceMotion ? nil : .smooth(duration: 0.4)) { isOpen.toggle() }
                }
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }

    private func row(_ finisher: Finisher) -> some View {
        let start = showsStart ? finisher.qualified.map { "\(finisher.team), started \($0.ordinal)" } : nil
        let isWinner = finisher.position == 1
        let value = isWinner ? result.shortWinningTime : finisher.gap
        let detail = showsPoints ? finisher.points.map(Self.pointsText) : isWinner ? "Winner" : finisher.gapSeconds == nil ? nil : "behind"
        let spokenGap = isWinner ? result.shortWinningTime : finisher.gapSeconds.map { "plus \(GapText.spoken($0))" }
            ?? finisher.gapText.map { $0.replacingOccurrences(of: "+", with: "plus ") }
        return ListRow(
            name: finisher.name, detail: start ?? finisher.team, value: value, valueDetail: detail, showsLine: !isWinner,
            spoken: ["Position \(finisher.position)", finisher.name, start ?? finisher.team, spokenGap, showsPoints ? detail : nil]
                .compactMap(\.self).joined(separator: ", ")
        ) {
            PositionBall(position: finisher.position)
        }
    }

    private func row(_ retired: Retirement) -> some View {
        let laps = retired.reason == "Did not start" ? nil : retired.laps.map { $0 == 1 ? "1 lap" : "\($0) laps" }
        return ListRow(
            name: retired.name, detail: retired.team, value: retired.reason, valueDetail: laps,
            showsLine: retired != result.retired.first
        ) {
            // Without a position the space stays, so the names line up.
            Color.clear.frame(width: 28, height: 1)
        }
    }

    private static func pointsText(_ points: Int) -> String {
        switch points {
        case 0: "No points"
        case 1: "1 point"
        default: "\(points) points"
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

/// "How he won", as one card.
struct ResultReasons: View {
    let title: String
    let reasons: [Reason]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 6)
            ForEach(reasons, id: \.self) { reason in
                if reason != reasons.first { Hairline() }
                VStack(alignment: .leading, spacing: 2) {
                    Text(reason.title).font(.headline).foregroundStyle(Color(.ink))
                    Text(reason.detail).font(.subheadline).foregroundStyle(Color(.inkSecondary))
                }
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 6)
        .panelCard()
        .padding(.horizontal, Theme.margin)
    }
}

/// The championship after the race.
struct ResultPoints: View {
    let rows: [PointsRow]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.element) { index, row in
                let behind = "\((rows.first?.points ?? 0) - row.points) behind"
                ListRow(
                    name: row.name, value: "\(row.points)", valueDetail: index == 0 ? "points" : behind, showsLine: index > 0,
                    spoken: "Position \(index + 1), \(row.name), \(row.points) points" + (index == 0 ? "" : ", \(behind)")
                ) {
                    PositionBall(position: index + 1)
                }
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }
}

extension ResultFact {
    /// The symbol on its small card.
    var symbol: String {
        switch label {
        case "Laps", "Distance": "stopwatch"
        case "Interruptions", "Safety cars", "Last restart": "flag"
        case "Finished": "flag.checkered"
        case "Biggest climb": "arrow.up.right"
        case "Pole position": "1.circle"
        case "Fastest lap": "bolt"
        case "On the lead lap": "car.2"
        case "Lead changes": "arrow.left.arrow.right"
        default: "info.circle"
        }
    }
}
