//
//  ResultsView.swift
//  Staccata
//

import SwiftUI

/// The Results tab: finished races, or the championship standings.
struct ResultsView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var shell = app.shell
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                SegmentBar(
                    segments: [(ResultsSection.races, "Races"), (.standings, "Standings")],
                    selection: $shell.resultsSection
                )
                .padding(.horizontal, Theme.margin)

                switch shell.resultsSection {
                case .races:
                    RaceResults(results: app.results)
                case .standings:
                    if let standings = shownStandings {
                        StandingsSection(standings: standings)
                            .id(standings.series)
                            .transition(.opacity)
                    } else {
                        EmptyNote(text: "No standings for the series you follow.")
                    }
                }
            }
            .animation(.easeInOut(duration: 0.25), value: shownStandings?.series)
            .padding(.bottom, 24)
            .pageBackground()
        }
        .tabBarExpandsAtTop()
        .pageHeader("Results") {
            switch shell.resultsSection {
            case .races: privacyButton
            case .standings: seriesMenu
            }
        }
        .background(Color(.appBackground))
        .sensoryFeedback(.selection, trigger: shell.standingsSeries)
    }

    /// The chosen series, or the first followed one that has standings.
    private var shownStandings: Standings? {
        app.standings.first { $0.series == app.shell.standingsSeries } ?? app.standings.first
    }

    private var privacyButton: some View {
        let isHiding = app.privacy.isHiding
        return Button {
            withAnimation(.easeInOut(duration: 0.35)) { app.privacy.isHiding.toggle() }
        } label: {
            Image(systemName: isHiding ? "eye.slash" : "eye")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color(.ink))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .headerGlass()
        .accessibilityLabel(isHiding ? "Show all results" : "Hide results until I reveal them")
    }

    @ViewBuilder
    private var seriesMenu: some View {
        if let shown = shownStandings {
            Menu {
                Picker("Series", selection: Binding(
                    get: { shown.series },
                    set: { app.shell.standingsSeries = $0 }
                )) {
                    ForEach(app.standings) { Text($0.series.label).tag($0.series) }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(shown.series.label)
                    Image(systemName: "chevron.up.chevron.down").imageScale(.small)
                }
                .font(.headline)
                .foregroundStyle(Color(.ink))
                .padding(.horizontal, 16)
                .frame(height: 44)
                .contentShape(Capsule())
            }
            .headerGlass(in: Capsule())
            .accessibilityLabel("Series, \(shown.series.label)")
        }
    }
}

struct EmptyNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.body)
            .foregroundStyle(Color(.inkSecondary))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 32)
            .padding(.top, 60)
    }
}

// MARK: - Races

private struct RaceResults: View {
    let results: [RaceResult]

    /// Results by month, newest first, as they come from the data.
    private var months: [(name: String, results: [RaceResult])] {
        var months: [(name: String, results: [RaceResult])] = []
        for result in results {
            if months.last?.name == result.month {
                months[months.count - 1].results.append(result)
            } else {
                months.append((result.month, [result]))
            }
        }
        return months
    }

    var body: some View {
        if results.isEmpty { EmptyNote(text: "No results for the series you follow.") }
        ForEach(Array(months.enumerated()), id: \.offset) { index, month in
            SectionHeading(title: month.name, top: index == 0 ? 22 : 44, bottom: 11)
            VStack(spacing: 10) {
                ForEach(month.results) { ResultCard(result: $0) }
            }
            .padding(.horizontal, Theme.margin)
        }
    }
}

/// One race: its track and the first three. A hidden result shows in place.
private struct ResultCard: View {
    let result: RaceResult
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isHidden: Bool { app.privacy.hides(result.id) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                app.shell.push(.result(id: result.id))
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    top
                    if !isHidden {
                        VStack(spacing: 0) {
                            ForEach(result.finishers.prefix(3)) { finisher in
                                ListRow(
                                    name: finisher.name, value: finisher.position == 1 ? "Winner" : finisher.gap,
                                    showsLine: finisher.position > 1
                                ) {
                                    PositionBall(position: finisher.position)
                                }
                            }
                        }
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .offset(y: -14)))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(spokenText)
            .accessibilityHint(isHidden ? "Opens the race, where you can show the result" : "Opens the result")
            // Beside the button above, because a button cannot sit inside another one.
            if isHidden { hiddenRow.transition(.opacity) }
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .clipShape(RoundedRectangle.card(34))
        .cardBackground(radius: 34)
    }

    @ViewBuilder
    private var top: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        layout {
            VStack(alignment: .leading, spacing: 1) {
                Text(result.tileTitle)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Color(.ink))
                    .padding(.bottom, 1)
                Group {
                    Text(result.seriesLabel)
                    Text(result.date)
                }
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            CircuitPicture(name: result.circuitImage, series: result.series, width: result.circuitImage == nil ? 104 : 136)
                .padding(.trailing, result.circuitImage == nil ? 4 : -8)
        }
        .multilineTextAlignment(.leading)
        .frame(minHeight: 92, alignment: .top)
        .padding(.bottom, 4)
    }

    private var hiddenRow: some View {
        HStack {
            Text("Result hidden")
                .font(.body)
                .foregroundStyle(Color(.inkSecondary))
                .accessibilityHidden(true)
            Spacer(minLength: 8)
            Button {
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : Theme.spring) { app.privacy.reveal(result.id) }
            } label: {
                Text("Show")
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                    .frame(minWidth: 60, minHeight: 44, alignment: .trailing)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Show the result of \(result.tileTitle)")
        }
    }

    private var spokenText: String {
        let race = "\(result.tileTitle), \(result.seriesLabel), \(result.date)"
        guard !isHidden else { return "\(race), result hidden" }
        let podium = result.finishers.prefix(3).map { finisher in
            let gap = finisher.position == 1 ? "winner" : finisher.gapSeconds.map { "plus \(GapText.spoken($0))" }
            return ["\(finisher.position)", finisher.name, gap].compactMap(\.self).joined(separator: ", ")
        }
        return ([race] + podium).joined(separator: ". ")
    }
}

// MARK: - Standings

private struct StandingsSection: View {
    let standings: Standings
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let leader = standings.rows.first {
            VStack(spacing: 10) {
                leadCard(leader)
                VStack(spacing: 0) {
                    ForEach(standings.rows) { row in
                        let isLeader = row.position == leader.position
                        let behind = "\(leader.points - row.points) behind"
                        ListRow(
                            name: row.name, detail: row.team, value: "\(row.points)", valueDetail: isLeader ? "points" : behind,
                            showsLine: !isLeader,
                            spoken: "Position \(row.position), \(row.name), \(row.team), \(row.points) points" + (isLeader ? "" : ", \(behind)")
                        ) {
                            PositionBall(position: row.position)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 5)
                .cardBackground(radius: 34)
                Text(standings.after)
                    .font(.footnote)
                    .foregroundStyle(Color(.inkSecondary))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
            }
            .padding(.horizontal, Theme.margin)
            .padding(.top, 16)
        }
    }

    /// "Antonelli leads by 41", and whether one win could change that.
    private func leadCard(_ leader: StandingRow) -> some View {
        let lead = leader.points - (standings.rows.dropFirst().first?.points ?? 0)
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
        return layout {
            VStack(alignment: .leading, spacing: 7) {
                Balanced {
                    Text(lead > 0 ? "\(leader.name) leads by \(lead)" : "\(leader.name) leads")
                        .font(.title2.bold())
                        .foregroundStyle(Color(.ink))
                }
                if let win = standings.series.pointsForWin {
                    Text(lead > win ? "That is more than a win is worth." : "One win could change that.")
                        .font(.subheadline)
                        .foregroundStyle(Color(.inkSecondary))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            SeriesHelmet(series: standings.series).frame(width: 170)
        }
        .padding(.leading, 20)
        .padding(.trailing, 6)
        .padding(.vertical, 12)
        .cardBackground(radius: 34)
    }
}

private extension Series {
    /// `nil` when it depends on the race.
    var pointsForWin: Int? {
        switch self {
        case .f1: 25
        case .indycar: 50
        case .wec, .imsa, .nascar, .gtwc: nil
        }
    }
}

#if DEBUG
#Preview("Races, light") { PreviewApp(tab: .results) }
#Preview("Races, dark") { PreviewApp(tab: .results).preferredColorScheme(.dark) }
#Preview("Hidden") { PreviewApp(tab: .results) { $0.privacy.isHiding = true } }
#Preview("Standings") { PreviewApp(tab: .results) { $0.shell.resultsSection = .standings } }
#Preview("Largest text") { PreviewApp(tab: .results).dynamicTypeSize(.accessibility5) }
#endif
