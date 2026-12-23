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
        .accessibilityLabel(isHiding ? "Show all results" : "Hide results until I tap them")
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
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Results by day, newest first, as they come from the data.
    private var groups: [(title: String, results: [RaceResult])] {
        var groups: [(title: String, results: [RaceResult])] = []
        for result in results {
            if groups.last?.title == result.group {
                groups[groups.count - 1].results.append(result)
            } else {
                groups.append((result.group, [result]))
            }
        }
        return groups
    }

    var body: some View {
        if results.isEmpty { EmptyNote(text: "No results for the series you follow.") }
        ForEach(groups, id: \.title) { group in
            Text(group.title)
                .font(.title3.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Theme.textMargin)
                .padding(.top, 25)
                .padding(.bottom, 11)
            let lead = group.results.first { $0 == results.first }
            if let lead {
                ResultButton(result: lead) { LeadCard(result: lead, isHidden: $0) }
                    .padding(.horizontal, Theme.margin)
                    .padding(.bottom, group.results.count > 1 ? 10 : 0)
            }
            let columns = Array(
                repeating: GridItem(.flexible(), spacing: 10, alignment: .top),
                count: typeSize.isAccessibilitySize ? 1 : 2
            )
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(group.results.filter { $0 != lead }) { result in
                    ResultButton(result: result) { ResultTile(result: result, isHidden: $0) }
                }
            }
            .padding(.horizontal, Theme.margin)
        }
    }
}

/// Opens a result. While results are hidden, the first tap only shows this one.
private struct ResultButton<Card: View>: View {
    let result: RaceResult
    @ViewBuilder let card: (Bool) -> Card
    @Environment(AppModel.self) private var app

    var body: some View {
        let isHidden = app.privacy.hides(result.id)
        Button {
            if isHidden {
                withAnimation(.easeInOut(duration: 0.35)) { app.privacy.reveal(result.id) }
            } else {
                app.shell.push(.result(id: result.id))
            }
        } label: {
            card(isHidden)
        }
        .buttonStyle(.pressable)
        .sensoryFeedback(.impact(weight: .light), trigger: isHidden) { _, isHidden in
            !isHidden && app.privacy.isHiding
        }
        .accessibilityLabel(
            isHidden
                ? "\(result.tileTitle), result hidden"
                : "\(result.tileTitle), \(result.tileWinner) won, \(result.tileDetail), \(result.tileMargin)"
        )
        .accessibilityHint(isHidden ? "Shows the result" : "Opens the result")
    }
}

private struct LeadCard: View {
    let result: RaceResult
    let isHidden: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    /// At the largest text sizes the words need the whole card, so the number steps aside.
    private var showsNumber: Bool { !typeSize.isAccessibilitySize }

    private var line: Color { result.series.onColor.opacity(0.28) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(result.tileTitle)
                .font(.subheadline.weight(.medium))
            HeroText(result.tileWinner)
                .blur(radius: isHidden ? 18 : 0)
                .padding(.trailing, showsNumber ? 130 : 0)
            Group {
                Text(result.tileDetail)
                    .font(.body)
                    .padding(.trailing, showsNumber ? 130 : 0)
                if let gaps = result.knownGaps {
                    GapSticks(gaps: Array(gaps.prefix(5)), style: sticks)
                        .padding(.top, 47)
                        .padding(.bottom, 12)
                } else {
                    Color.clear.frame(height: 86)
                }
                ForEach(result.finishers.dropFirst().prefix(2)) { finisher in
                    Hairline(color: line)
                    row(finisher)
                }
            }
            .opacity(isHidden ? 0 : 1)
        }
        .foregroundStyle(result.series.onColor)
        .padding(.horizontal, 20)
        .padding(.top, 19)
        .padding(.bottom, 8.5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .topTrailing) {
            if showsNumber {
                NumberPicture(name: result.numberImage, width: 204, isHidden: isHidden)
                    .offset(x: 20, y: 14)
            }
        }
        .overlay(alignment: .bottomLeading) {
            if isHidden { ShowPill().padding(16).transition(.opacity) }
        }
        .seriesCard(result.series, radius: 32)
    }

    private var sticks: GapSticks.Style {
        let color = result.series.onColor
        return .init(
            firstHeight: 26, podiumHeight: 18, otherHeight: 18,
            firstColor: color, podiumColor: color.opacity(0.8), otherColor: color.opacity(0.8),
            baseline: color.opacity(0.45)
        )
    }

    private func row(_ finisher: Finisher) -> some View {
        HStack(spacing: 0) {
            Text("\(finisher.position)")
                .font(.headline)
                .opacity(0.8)
                .padding(.trailing, 6)
                .frame(minWidth: 26, alignment: .leading)
            SplitRow {
                Text(finisher.name).font(.headline)
            } trailing: {
                if let gap = finisher.gapSeconds {
                    Text(GapText.gap(gap))
                        .font(.subheadline.weight(.medium))
                        .monospacedDigit()
                }
            }
        }
        .frame(minHeight: 38.5)
    }
}

private struct ResultTile: View {
    let result: RaceResult
    let isHidden: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(result.tileTitle)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
            Text(result.tileWinner)
                .font(.title.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .blur(radius: isHidden ? 18 : 0)
            Spacer(minLength: typeSize.isAccessibilitySize ? 12 : 110)
            SplitRow {
                Text(result.tileDetail)
            } trailing: {
                Text(result.tileMargin).monospacedDigit()
            }
            .font(.footnote.weight(.medium))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .opacity(isHidden ? 0 : 1)
        }
        .foregroundStyle(result.series.onColor)
        .padding(.horizontal, 16)
        .padding(.top, 15)
        .padding(.bottom, 13)
        .frame(maxWidth: .infinity, minHeight: 226, alignment: .leading)
        .background(alignment: .bottom) {
            if !typeSize.isAccessibilitySize {
                NumberPicture(name: result.numberImage, width: nil, isHidden: isHidden)
                    .padding(.bottom, 23)
            }
        }
        .overlay(alignment: .bottomLeading) {
            if isHidden { ShowPill().padding(.leading, 16).padding(.bottom, 8).transition(.opacity) }
        }
        .seriesCard(result.series, radius: 28)
    }
}

/// The winner's car number.
private struct NumberPicture: View {
    let name: String
    /// `nil` fills the available width.
    let width: CGFloat?
    let isHidden: Bool

    var body: some View {
        Image(name)
            .resizable()
            .aspectRatio(4 / 3, contentMode: .fit)
            .frame(width: width)
            .blur(radius: isHidden ? 34 : 0)
            .opacity(isHidden ? 0.6 : 1)
            .accessibilityHidden(true)
    }
}

// MARK: - Standings

private struct StandingsSection: View {
    let standings: Standings

    private var leader: StandingRow? { standings.rows.first }

    var body: some View {
        if let leader {
            VStack(spacing: 12) {
                LeaderCard(leader: leader, clear: leader.points - (standings.rows.dropFirst().first?.points ?? 0), standings: standings)
                VStack(spacing: 0) {
                    ForEach(standings.rows.dropFirst()) { row in
                        if row != standings.rows.dropFirst().first { Hairline().padding(.leading, 52).padding(.trailing, 18) }
                        StandingLine(row: row, leaderPoints: leader.points, color: standings.series.color)
                    }
                }
                .padding(.vertical, 4)
                .cardBackground(radius: 30)
            }
            .padding(.horizontal, Theme.margin)
            .padding(.top, 16)
        }
    }
}

private struct LeaderCard: View {
    let leader: StandingRow
    let clear: Int
    let standings: Standings
    @ScaledMetric(relativeTo: .largeTitle) private var pointsSize = 52.0
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SplitRow(alignment: .firstTextBaseline) {
                Text("Leader")
            } trailing: {
                Text(standings.after)
            }
            .font(.subheadline.weight(.medium))
            Spacer(minLength: 18)
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(alignment: .bottom, spacing: 8))
            layout {
                VStack(alignment: .leading, spacing: 0) {
                    HeroText(leader.name)
                    Text("\(leader.team), \(clear) clear")
                        .font(.body)
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                VStack(alignment: .trailing, spacing: -5) {
                    Text("\(leader.points)")
                        .font(.system(size: pointsSize, weight: .bold))
                        .fixedSize()
                    Text("points").font(.subheadline)
                }
            }
        }
        .foregroundStyle(standings.series.onColor)
        .padding(.horizontal, 20)
        .padding(.top, 17)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, minHeight: 156, alignment: .leading)
        .seriesCard(standings.series, radius: 32)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Leader, \(leader.name), \(leader.team), \(leader.points) points, \(clear) clear. \(standings.after)")
    }
}

private struct StandingLine: View {
    let row: StandingRow
    let leaderPoints: Int
    let color: Color

    private var share: Double { leaderPoints > 0 ? Double(row.points) / Double(leaderPoints) : 0 }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Text("\(row.position)")
                .font(.title3.weight(.semibold))
                .padding(.trailing, 8)
                .frame(minWidth: 36, alignment: .leading)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) { name; team }
                        VStack(alignment: .leading, spacing: 0) { name; team }
                    }
                    Spacer(minLength: 8)
                    Text("\(row.points)")
                        .font(.headline)
                        .monospacedDigit()
                }
                Capsule()
                    .fill(Color(.surfaceFill))
                    .frame(height: 6)
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule().fill(color).frame(width: proxy.size.width * share)
                        }
                    }
            }
        }
        .foregroundStyle(Color(.ink))
        .padding(.leading, 16)
        .padding(.trailing, 18)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .frame(minHeight: 63.5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Position \(row.position), \(row.name), \(row.team), \(row.points) points")
    }

    private var name: some View { Text(row.name).font(.headline) }

    private var team: some View {
        Text(row.team).font(.footnote).foregroundStyle(Color(.inkSecondary))
    }
}

#if DEBUG
#Preview("Races, light") { PreviewApp(tab: .results) }
#Preview("Races, dark") { PreviewApp(tab: .results).preferredColorScheme(.dark) }
#Preview("Hidden") { PreviewApp(tab: .results) { $0.privacy.isHiding = true } }
#Preview("Standings") { PreviewApp(tab: .results) { $0.shell.resultsSection = .standings } }
#Preview("Largest text") { PreviewApp(tab: .results).dynamicTypeSize(.accessibility5) }
#endif
