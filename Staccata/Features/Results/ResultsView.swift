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
                .padding(.top, 6 + PageHeader.drop)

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
                .fontWeight(.semibold)
                .font(.body.weight(.semibold))
                .foregroundStyle(isHiding ? Color(.brandAccent) : Color(.ink))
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
                .font(.subheadline.weight(.semibold))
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
            SectionHeading(title: month.name, top: index == 0 ? 22 : 18, bottom: 0)
            ForEach(month.results) { result in
                ResultRow(result: result)
                    .overlay(alignment: .bottom) {
                        if result != month.results.last { Hairline().padding(.horizontal, Theme.textMargin) }
                    }
            }
        }
    }
}

/// One race: its track and the first three. Opens the race page, where a hidden result can be revealed too.
private struct ResultRow: View {
    let result: RaceResult
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var lineHeight = 21.0
    @ScaledMetric(relativeTo: .subheadline) private var positionWidth = 18.0

    private var isHidden: Bool { app.privacy.hides(result.id) }
    private var isLarge: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                app.shell.push(.result(id: result.id))
            } label: {
                label
            }
            .buttonStyle(.pressable)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(spokenText)
            .accessibilityHint(isHidden ? "Opens the race, where you can reveal the result" : "Opens the result")
            if isLarge, isHidden { showButton.padding(.horizontal, Theme.textMargin).padding(.bottom, 14) }
        }
        // On top of the row, because a button cannot sit inside another one.
        .overlayPreferenceValue(LinesKey.self) { lines in
            if let lines, isHidden, !isLarge {
                GeometryReader { proxy in
                    let frame = proxy[lines]
                    showButton
                        .frame(width: frame.width, height: max(44, frame.height), alignment: .trailing)
                        .offset(x: frame.minX, y: frame.midY - max(44, frame.height) / 2)
                }
                .transition(.opacity)
            }
        }
    }

    private var label: some View {
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            picture
                .frame(width: 132, height: 99)
                .padding(.leading, -12)
            VStack(alignment: .leading, spacing: 3) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) { title; Spacer(minLength: 0); day }
                    VStack(alignment: .leading, spacing: 0) { title; day }
                }
                lines.anchorPreference(key: LinesKey.self, value: .bounds) { $0 }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Theme.textMargin)
        .padding(.vertical, isLarge ? 14 : 6)
        .frame(minHeight: 113)
        .contentShape(Rectangle())
    }

    /// A race without a track shows the winner's number, but never before the result may be seen.
    @ViewBuilder
    private var picture: some View {
        if result.circuitImage == nil, isHidden {
            SeriesMark(series: result.series, size: 52).transition(.opacity)
        } else {
            CircuitPicture(name: result.circuitImage ?? result.numberImage, series: result.series, width: 132)
                .transition(.opacity)
        }
    }

    private var title: some View {
        Text(result.tileTitle).font(.headline).foregroundStyle(Color(.ink))
    }

    private var day: some View {
        Text("\(result.seriesLabel), \(result.shortDate)").font(.footnote).foregroundStyle(Color(.inkSecondary))
    }

    @ViewBuilder
    private var lines: some View {
        if isHidden {
            Text("Result hidden")
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
                // As high as the three lines, so nothing moves when they come in.
                .frame(maxWidth: .infinity, minHeight: isLarge ? nil : 3 * lineHeight, alignment: .leading)
                .transition(.opacity)
        } else {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(result.finishers.prefix(3)) { line($0) }
            }
            .transition(.opacity)
        }
    }

    private func line(_ finisher: Finisher) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text("\(finisher.position)")
                .foregroundStyle(Color(.inkSecondary))
                .frame(width: positionWidth, alignment: .leading)
            SplitRow(alignment: .firstTextBaseline) {
                Text(finisher.name)
                    .fontWeight(finisher.position == 1 ? .semibold : .regular)
                    .foregroundStyle(Color(.ink))
            } trailing: {
                if let gap = finisher.gap {
                    Text(gap).monospacedDigit().foregroundStyle(Color(.inkSecondary))
                }
            }
        }
        .font(.subheadline)
        .frame(minHeight: lineHeight)
    }

    private var showButton: some View {
        Button {
            withAnimation(.easeOut(duration: 0.25)) { app.privacy.reveal(result.id) }
        } label: {
            Text("Show")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(.brandAccent))
                .frame(minWidth: 44, minHeight: 44, alignment: isLarge ? .leading : .trailing)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Show the result of \(result.tileTitle)")
    }

    private var spokenText: String {
        let race = "\(result.tileTitle), \(result.seriesLabel), \(result.date)"
        guard !isHidden else { return "\(race), result hidden" }
        let podium = result.finishers.prefix(3).map { finisher in
            let gap = finisher.position == 1 ? nil : finisher.gapSeconds.map { "plus \(GapText.spoken($0))" }
            return ["\(finisher.position)", finisher.name, gap].compactMap(\.self).joined(separator: ", ")
        }
        return ([race] + podium).joined(separator: ". ")
    }

    /// Where the three lines are in the row.
    private struct LinesKey: PreferenceKey {
        static let defaultValue: Anchor<CGRect>? = nil

        static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
    }
}

// MARK: - Standings

private struct StandingsSection: View {
    let standings: Standings

    var body: some View {
        if let leader = standings.rows.first {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Drivers’ Championship")
                        .font(.title2.bold())
                        .foregroundStyle(Color(.ink))
                        .accessibilityAddTraits(.isHeader)
                    summary(leader)
                }
                .padding(.top, 20)
                .padding(.bottom, 14)
                ForEach(standings.rows) { row in
                    StandingLine(row: row, series: standings.series, leaderPoints: leader.points)
                }
            }
            .padding(.horizontal, Theme.textMargin)
        }
    }

    /// "Antonelli leads by 41, after Barcelona"
    private func summary(_ leader: StandingRow) -> some View {
        let lead = leader.points - (standings.rows.dropFirst().first?.points ?? 0)
        let after = standings.after.prefix(1).lowercased() + standings.after.dropFirst()
        let main = Text(lead > 0 ? "\(leader.name) leads by \(lead)" : "\(leader.name) leads")
            .fontWeight(.semibold)
            .foregroundStyle(Color(.ink))
        return Text("\(main)\(Text(", \(after)").foregroundStyle(Color(.inkSecondary)))")
            .font(.subheadline)
    }
}

private struct StandingLine: View {
    let row: StandingRow
    let series: Series
    let leaderPoints: Int
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .footnote) private var ballSize = 25.0

    private var isTop: Bool { row.position <= 3 }
    private var font: Font { isTop ? .title.bold() : .headline }
    private var share: Double { leaderPoints > 0 ? Double(row.points) / Double(leaderPoints) : 0 }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 10) {
                position
                SplitRow {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 9) { name.fixedSize(); team.fixedSize() }
                        VStack(alignment: .leading, spacing: 0) { name; team }
                    }
                } trailing: {
                    Text("\(row.points)").font(font).monospacedDigit().foregroundStyle(Color(.ink))
                }
            }
            .frame(minHeight: isTop ? 34 : 22)
            ShareBar(series: series, share: share, middle: isTop ? 14 : 16, height: 44)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Position \(row.position), \(row.name), \(row.team), \(row.points) points")
    }

    @ViewBuilder
    private var position: some View {
        if isTop {
            PositionBall(position: row.position)
        } else {
            Text("\(row.position)")
                .font(.headline)
                .foregroundStyle(Color(.inkSecondary))
                .fixedSize()
                .frame(minWidth: ballSize)
        }
    }

    private var name: some View {
        Text(row.name).font(font).foregroundStyle(Color(.ink))
    }

    private var team: some View {
        Text(row.team).font(.subheadline).foregroundStyle(Color(.inkSecondary))
    }
}

#if DEBUG
#Preview("Races, light") { PreviewApp(tab: .results) }
#Preview("Races, dark") { PreviewApp(tab: .results).preferredColorScheme(.dark) }
#Preview("Hidden") { PreviewApp(tab: .results) { $0.privacy.isHiding = true } }
#Preview("Standings") { PreviewApp(tab: .results) { $0.shell.resultsSection = .standings } }
#Preview("Largest text") { PreviewApp(tab: .results).dynamicTypeSize(.accessibility5) }
#endif
