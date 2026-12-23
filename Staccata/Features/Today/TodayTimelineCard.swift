//
//  TodayTimelineCard.swift
//  Staccata
//

import SwiftUI

/// Every race today on one time axis from 8:00 AM to 6:30 PM.
struct TodayTimelineCard: View {
    let races: [RaceWeekend]
    let now: Date
    @Environment(AppModel.self) private var app

    private static let firstHour = 8.0
    private static let hours = 10.5

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            overlapSentence
            ForEach(races) { weekend in
                Button { app.open(weekend) } label: { row(weekend) }
                    .buttonStyle(.pressable)
                    .padding(.top, 13)
            }
            axis.padding(.top, 10)
        }
        .padding(.horizontal, 18)
        .padding(.top, 16)
        .padding(.bottom, 14)
        .cardBackground(radius: 30)
        .padding(.horizontal, Theme.margin)
    }

    /// Only when two races are live and end within 15 minutes of each other.
    @ViewBuilder
    private var overlapSentence: some View {
        let live = app.liveWeekends
        if live.count == 2, abs(live[0].raceEnd.timeIntervalSince(live[1].raceEnd)) <= 15 * 60 {
            let finish = Text("around \(RaceTime.clock(min(live[0].raceEnd, live[1].raceEnd)))").fontWeight(.semibold)
            Text("\(live[0].spokenName) and \(live[1].spokenName) overlap, and both finish \(finish).")
                .font(.body)
                .lineSpacing(1)
                .foregroundStyle(Color(.ink))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 2)
        }
    }

    private func row(_ weekend: RaceWeekend) -> some View {
        let isLive = app.isLive(weekend)
        return VStack(alignment: .leading, spacing: 8) {
            SplitRow(alignment: .firstTextBaseline) {
                Text(weekend.title)
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                    .multilineTextAlignment(.leading)
            } trailing: {
                Text(status(weekend))
                    .font(.subheadline.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(isLive ? Color(.ink) : Color(.inkSecondary))
            }
            track(weekend)
        }
        .accessibilityElement(children: .combine)
    }

    private func status(_ weekend: RaceWeekend) -> String {
        if app.isLive(weekend), let live = app.live.snapshot(weekend.id) { return live.shortProgress }
        if weekend.raceEnd <= now { return "Finished" }
        return RaceTime.time(weekend.raceStart)
    }

    private func track(_ weekend: RaceWeekend) -> some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let start = x(weekend.raceStart, width)
            let end = x(weekend.raceEnd, width)
            Capsule().fill(Color(.surfaceFill))
            Capsule()
                .fill(weekend.series.color)
                .frame(width: max(12, end - start))
                .offset(x: min(start, width - 12))
            Rectangle()
                .fill(Color(.ink))
                .frame(width: 2, height: 20)
                .padding(.horizontal, 2)
                .background(Color(.card))
                .position(x: x(now, width), y: 6)
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }

    private var axis: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let nowX = x(now, width)
            ForEach([12, 14, 16, 18], id: \.self) { hour in
                let hourX = (Double(hour) - Self.firstHour) / Self.hours * width
                if abs(hourX - nowX) > 32 {
                    Text(hour == 12 ? "Noon" : hour == 18 ? "6 PM" : "\(hour - 12)")
                        .fontWeight(.medium)
                        .foregroundStyle(Color(.inkSecondary))
                        .fixedSize()
                        .position(x: hourX, y: 8)
                }
            }
            Text("Now")
                .fontWeight(.bold)
                .foregroundStyle(Color(.ink))
                .fixedSize()
                .position(x: min(max(nowX, 13), width - 13), y: 8)
        }
        .font(.caption)
        // The axis is a picture of time, so its labels stop growing before they overlap.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .frame(height: 16)
        .accessibilityHidden(true)
    }

    private func x(_ date: Date, _ width: CGFloat) -> CGFloat {
        let fraction = (RaceTime.hour(of: date, on: now) - Self.firstHour) / Self.hours
        return min(max(fraction, 0), 1) * width
    }
}

extension RaceWeekend {
    /// "Spa" instead of "Spa 24 Hours", for use in a sentence.
    var spokenName: String { shortTitle.replacingOccurrences(of: " 24 Hours", with: "") }
}
