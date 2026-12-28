//
//  PeopleWidgets.swift
//  StaccataWidgets
//

import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Last result

struct LastResultWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LastResult", provider: RaceProvider()) { LastResultView(entry: $0).environment(\.seriesPalette, $0.palette) }
            .configurationDisplayName("Last Result")
            .description("The first three, once you want to know.")
            .supportedFamilies([.systemSmall])
            .contentMarginsDisabled()
    }
}

struct LastResultView: View {
    let entry: RaceEntry

    var body: some View {
        if let state = entry.state, let result = state.result {
            if state.isResultHidden {
                hidden(result, state).widgetCard(link: .result(result.id))
            } else {
                ThreeRows(title: result.tileTitle, rows: result.finishers.prefix(3).map { ThreeRows.Row(id: $0.position, name: $0.name) })
                    .widgetCard(link: .result(result.id))
                    .oneSentence(state.spokenResult)
            }
        } else {
            NothingYet(text: entry.state == nil ? "" : "No results yet").widgetCard(link: nil)
        }
    }

    private func hidden(_ result: RaceResult, _ state: WidgetState) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(result.tileTitle).font(.headline).ink()
                Text("Result hidden").font(.subheadline).inkSecondary()
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .oneSentence(state.spokenResult)
            GeometryReader { proxy in
                if proxy.size.height > 24 {
                    WidgetTrack(circuit: result.circuitImage, size: .small, width: min(120, proxy.size.height * 1.3 * 4 / 3))
                        .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
                }
            }
            ShowResultButton(result: result)
        }
        .padding(16)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

private struct ShowResultButton: View {
    let result: RaceResult
    @Environment(\.widgetRenderingMode) private var mode

    var body: some View {
        Button(intent: ShowResultIntent(resultID: result.id)) {
            Text("Show")
                .font(.subheadline.weight(.semibold))
                .ink()
                .frame(maxWidth: .infinity, minHeight: 34)
                .background(mode == .fullColor ? Color(.solidFill) : Color.primary.opacity(0.2), in: .capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Show the result of \(result.tileTitle)")
    }
}

// MARK: - Standings

struct StandingsWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Standings", intent: PickSeriesIntent.self, provider: StandingsProvider()) {
            StandingsWidgetView(entry: $0).environment(\.seriesPalette, $0.palette)
        }
        .configurationDisplayName("Standings")
        .description("The first three of a season. Hold the widget to pick a series.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct StandingsWidgetView: View {
    let entry: RaceEntry

    var body: some View {
        if let standings = entry.standings {
            ThreeRows(title: standings.series.label, rows: standings.rows.prefix(3).map {
                ThreeRows.Row(id: $0.position, name: $0.name, value: "\($0.points)")
            })
            .widgetCard(link: .standings(standings.series))
            .oneSentence(standings.spoken)
        } else {
            Color.clear.widgetCard(link: nil)
        }
    }
}

// MARK: - Your helmet

struct HelmetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Helmet", provider: RaceProvider()) { HelmetWidgetView(entry: $0).environment(\.seriesPalette, $0.palette) }
            .configurationDisplayName("Your Helmet")
            .description("Painted your way, with the days to go.")
            .supportedFamilies([.systemSmall])
            .contentMarginsDisabled()
    }
}

struct HelmetWidgetView: View {
    let entry: RaceEntry

    var body: some View {
        if let state = entry.state {
            let race = state.coming?.races.first
            PictureWidget(title: state.daysToGo ?? "Your helmet", detail: race.map { "until \($0.spokenName)" } ?? "") { width in
                WidgetHelmet(paint: state.helmet, width: min(140, width)).offset(x: 10, y: 2)
            }
            .widgetCard(link: .profile)
            .oneSentence([state.daysToGo, race.map { "until \($0.spokenName)" }, "on your helmet"].compactMap(\.self).joined(separator: " "))
        } else {
            Color.clear.widgetCard(link: nil)
        }
    }
}
