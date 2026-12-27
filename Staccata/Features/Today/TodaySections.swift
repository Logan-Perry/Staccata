//
//  TodaySections.swift
//  Staccata
//

import SwiftUI

/// The next two days that have races.
struct ComingUp: View {
    struct Day: Identifiable {
        let date: Date
        let races: [RaceWeekend]

        var id: Date { date }
    }

    let days: [Day]
    let now: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: 30) {
            ForEach(days) { day in
                VStack(alignment: .leading, spacing: 4) {
                    SplitRow(alignment: .firstTextBaseline) {
                        Text(name(of: day.date))
                            .font(.headline)
                            .foregroundStyle(Color(.ink))
                    } trailing: {
                        Text(RaceTime.monthDay(day.date))
                            .font(.subheadline)
                            .foregroundStyle(Color(.inkSecondary))
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: 6, alignment: .top), count: isLarge ? 1 : 2),
                        alignment: .leading, spacing: 20
                    ) {
                        ForEach(day.races) { NextRace(weekend: $0) }
                    }
                }
            }
        }
        .padding(.horizontal, Theme.textMargin)
    }

    private func name(of date: Date) -> String {
        let weekday = RaceTime.weekday(date)
        return switch RaceTime.days(from: now, to: date) {
        case 7: "Next \(weekday)"
        case 14: "The \(weekday) after"
        default: weekday
        }
    }
}

private struct NextRace: View {
    let weekend: RaceWeekend
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let track = weekend.trackKey(in: "next")
        Button {
            app.open(weekend, from: track)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Group {
                    if let image = weekend.circuitImage {
                        TrackPicture(name: image, key: track)
                    } else {
                        FallbackCircuit(series: weekend.series).aspectRatio(4 / 3, contentMode: .fit)
                    }
                }
                .padding(.bottom, 2)
                Text(weekend.title)
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                Text(RaceTime.shortTime(weekend.raceStart))
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.pressable)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the race")
    }
}

/// The lead story and two headlines from elsewhere, as plain text.
struct WorthReading: View {
    let lead: Article
    let headlines: [Headline]
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @ScaledMetric(relativeTo: .title) private var leadWidth = 290.0
    @ScaledMetric(relativeTo: .title3) private var headlineWidth = 236.0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                app.shell.push(.article(id: lead.id))
            } label: {
                story(lead.title, font: .title.bold(), width: leadWidth, source: lead.shortByline, spacing: 3)
                    .padding(.bottom, 15)
            }
            .accessibilityElement(children: .combine)
            ForEach(headlines) { headline in
                Hairline()
                Button {
                    openURL(headline.url)
                } label: {
                    story(
                        headline.title, font: .title3.weight(.semibold), width: headlineWidth,
                        source: "\(headline.source), \(headline.spokenWhen(now: app.now))", spacing: 4
                    )
                    .padding(.vertical, 14)
                }
                .accessibilityLabel("\(headline.title), opens \(headline.source)")
                .accessibilityAddTraits(.isLink)
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, Theme.textMargin)
    }

    private func story(_ title: String, font: Font, width: CGFloat, source: String, spacing: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(title)
                .font(font)
                .foregroundStyle(Color(.ink))
                .frame(maxWidth: width, alignment: .leading)
            Text(source)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

extension Headline {
    /// "today", "yesterday", "Friday" up to six days back, and "June 21" before that.
    func spokenWhen(now: Date) -> String {
        guard let day = RaceTime.day(from: date) else { return date }
        return switch RaceTime.days(from: day, to: now) {
        case ...0: "today"
        case 1: "yesterday"
        case 2...6: RaceTime.weekday(day)
        default: RaceTime.monthDay(day)
        }
    }
}
