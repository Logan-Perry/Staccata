//
//  RaceRowView.swift
//  Staccata
//

import SwiftUI

/// One session in the race list: time, accent bar, name and subtitle, and the track outline when available.
struct RaceRowView: View {
    let session: RaceSession

    private let accentBarWidth: CGFloat = 3
    @ScaledMetric(relativeTo: .headline) private var timeColumnWidth: CGFloat = 60

    private var color: Color {
        CalendarStyle.color(for: session.seriesID)
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(spacing: 1) {
                Text(CalendarFormatters.clockTime.string(from: session.start))
                    .font(.headline)
                    .monospacedDigit()
                Text(verbatim: "\(CalendarFormatters.meridiem.string(from: session.start)) \(CalendarFormatters.zoneAbbreviation(for: session.start))")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .frame(width: timeColumnWidth)

            VStack(alignment: .leading, spacing: 2) {
                Text(session.name)
                    .font(.title3.weight(.semibold))
                    .lineLimit(2)
                Text(session.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(.leading, accentBarWidth + 12)
            // The accent bar runs the full height of the text, however many lines the name wraps to.
            .background(alignment: .leading) {
                Capsule()
                    .fill(color)
                    .frame(width: accentBarWidth)
            }

            Spacer(minLength: 0)

            if let trackId = session.trackId {
                Image(trackId)
                    .resizable()
                    .renderingMode(.template)
                    .scaledToFit()
                    .foregroundStyle(color)
                    .frame(width: 64, height: 56)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(.rect)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    /// For example "Monaco Grand Prix, Formula 1 • Qualifying, 10:00 AM EDT".
    private var accessibilityText: String {
        let time = CalendarFormatters.spokenTime.string(from: session.start)
        let zone = CalendarFormatters.zoneAbbreviation(for: session.start)
        return "\(session.name), \(session.subtitle), \(time) \(zone)"
    }
}

#Preview("Race rows", traits: .sizeThatFitsLayout) {
    let race = RaceSession(
        id: "preview-race",
        weekendId: "preview",
        seriesID: "F1",
        name: "Monaco Grand Prix",
        kind: .race,
        start: FixedDateProvider.defaultDate,
        timeConfirmed: true,
        trackId: nil
    )
    let qualifying = RaceSession(
        id: "preview-qualifying",
        weekendId: "preview",
        seriesID: "WEC",
        name: "24 Hours of Le Mans",
        kind: .qualifying,
        start: FixedDateProvider.defaultDate.addingTimeInterval(-90 * 60),
        timeConfirmed: false,
        trackId: "Imola"
    )
    VStack(spacing: 0) {
        RaceRowView(session: race)
        Divider().padding(.horizontal, 16)
        RaceRowView(session: qualifying)
    }
    .glassEffect(.regular, in: .rect(cornerRadius: CalendarMetrics.dayCardCornerRadius))
    .padding()
}
