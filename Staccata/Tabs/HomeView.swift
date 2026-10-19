//
//  HomeView.swift
//  Staccata
//
//  Created by Logan Perry on 10/18/26.
//

import SwiftUI

struct HomeView: View {
    /// Called when the "Upcoming Races" header is tapped, so the parent can switch tabs.
    var onShowUpcoming: () -> Void = {}

    var body: some View {
        NavigationStack {
            content
                .toolbarVisibility(.hidden, for: .navigationBar)
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                Text("Live")
                    .font(.title2.weight(.semibold))

                NavigationLink {
                    LiveRaceView(race: .sample)
                } label: {
                    LiveRaceCard(race: .sample)
                }
                .buttonStyle(.plain)

                Button(action: onShowUpcoming) {
                    HStack(spacing: 6) {
                        Text("Upcoming Races")
//                        Spacer()
//                        Image(systemName: "chevron.right")
//                            .foregroundStyle(.primary)
                    }
                    .font(.title2.weight(.semibold))
                    // Make the empty space between the text and arrow tappable too.
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .padding(.top, 16)

                VStack(spacing: 14) {
                    ForEach(UpcomingRace.samples) { race in
                        // Only races with detail info open a detail screen for now.
                        if let detail = race.detail {
                            NavigationLink {
                                UpcomingRaceView(race: race, detail: detail)
                            } label: {
                                UpcomingRaceRow(race: race)
                            }
                            .buttonStyle(.plain)
                        } else {
                            UpcomingRaceRow(race: race)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Color(.systemBackground))
    }

    private var header: some View {
        HStack {
            Text("Staccata")
                .font(.largeTitle.weight(.bold))

            Spacer()

            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 36))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
                .shadow(color: .black.opacity(0.1), radius: 6, y: 2)
                .accessibilityLabel("Profile")
        }
        .padding(.top, 8)
    }
}

// MARK: - Live Race Card

private struct LiveRaceCard: View {
    let race: LiveRace

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(race.series)
                        .font(.title3.weight(.medium))
                    Text(race.eventName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                LiveBadge()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()

            VStack(spacing: 20) {
                ForEach(race.standings.prefix(3)) { standing in
                    HStack {
                        Text("\(standing.position).")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                        Text(standing.driver)
                            .fontWeight(.semibold)
                        Spacer()
                        Text(standing.gap)
                            .foregroundStyle(.secondary)
                    }
                    .font(.body)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)

            Divider()

            HStack(spacing: 20) {
                ProgressView(value: Double(race.currentLap), total: Double(race.totalLaps))
                    .tint(.red)

                Text("Lap \(race.currentLap) of \(race.totalLaps)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

private struct LiveBadge: View {
    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(.red)
                .frame(width: 22, height: 22)
            Text("Live")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.red)
        }
        .padding(.leading, 12)
        .padding(.trailing, 16)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .capsule)
    }
}

// MARK: - Upcoming Race Row

private struct UpcomingRaceRow: View {
    let race: UpcomingRace

    @Environment(\.colorScheme) private var colorScheme

    private let badgeWidth: CGFloat = 60
    private let badgeHeight: CGFloat = 76
    private let inset: CGFloat = 6

    /// The row's corner radius is the badge's radius plus the inset, so the two
    /// corners share a center and stay an even distance apart (concentric).
    private var rowCornerRadius: CGFloat {
        badgeWidth / 2 + inset
    }

    private static func spaceAboveCaps(_ style: UIFont.TextStyle) -> CGFloat {
        let font = UIFont.preferredFont(forTextStyle: style)
        return font.lineHeight + font.descender - font.capHeight
    }

    private static func spaceBelowBaseline(_ style: UIFont.TextStyle) -> CGFloat {
        -UIFont.preferredFont(forTextStyle: style).descender
    }

    var body: some View {
        HStack(spacing: 14) {
            // Text lines include empty space above capitals and below the baseline. Trim both
            // so the badge centers the visible glyphs instead of the line boxes.
            VStack(spacing: 6) {
                Text(race.date, format: .dateTime.month(.abbreviated))
                    .font(.title3.weight(.light))
                    .textCase(.uppercase)
                    .padding(.top, -Self.spaceAboveCaps(.title3))
                    .padding(.bottom, -Self.spaceBelowBaseline(.title3))
                Text(race.date, format: .dateTime.day())
                    .font(.title.weight(.medium))
                    .padding(.top, -Self.spaceAboveCaps(.title1))
                    .padding(.bottom, -Self.spaceBelowBaseline(.title1))
            }
            .foregroundStyle(.red)
            .frame(width: badgeWidth, height: badgeHeight)
            // A raised pill with a top-edge highlight so the date pops off the row's glass.
            .background(Color(.tertiarySystemBackground), in: .capsule)
            .overlay {
                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: colorScheme == .dark
                                ? [.white.opacity(0.25), .white.opacity(0.05)]
                                : [.white, .black.opacity(0.06)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1.5
                    )
            }
            .shadow(color: .black.opacity(colorScheme == .dark ? 0.4 : 0.12), radius: 6, y: 3)

            VStack(alignment: .leading, spacing: 2) {
                Text(race.name)
                    .font(.title3.weight(.medium))
                Text("\(race.series) • \(race.date, format: .dateTime.hour().minute()) EST")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(inset)
        .glassEffect(.regular, in: .rect(cornerRadius: rowCornerRadius))
    }
}

// MARK: - Sample Data

/// Placeholder models used until real race data is wired up.
struct LiveRace {
    struct Standing: Identifiable {
        let position: Int
        let driver: String
        let gap: String
        var id: Int { position }
    }

    struct Circuit {
        let name: String
        let length: String
        let turns: Int
        let country: String
    }

    struct FastestLap {
        let time: String
        let driver: String
    }

    let series: String
    let eventName: String
    let circuit: Circuit
    let fastestLap: FastestLap
    let standings: [Standing]
    let currentLap: Int
    let totalLaps: Int

    static let sample = LiveRace(
        series: "Formula 1",
        eventName: "Japanese Grand Prix",
        circuit: Circuit(name: "Suzuka Circuit", length: "5.807km", turns: 18, country: "Japan"),
        fastestLap: FastestLap(time: "1:21.4", driver: "Lewis Hamilton"),
        standings: [
            Standing(position: 1, driver: "M. Verstappen", gap: "Leader"),
            Standing(position: 2, driver: "G. Russell", gap: "+4.2s"),
            Standing(position: 3, driver: "L. Hamilton", gap: "+9.4s"),
            Standing(position: 4, driver: "K. Antonelli", gap: "+12.3s"),
            Standing(position: 5, driver: "L. Norris", gap: "+15.7s")
        ],
        currentLap: 43,
        totalLaps: 53
    )
}

struct UpcomingRace: Identifiable, Hashable {
    struct Session: Identifiable {
        let name: String
        let time: String
        var isMainEvent = false
        var id: String { name }
    }

    /// Extra info shown on the race's detail screen. Only some sample races have it.
    struct Detail {
        let seriesName: String
        let eventName: String
        let circuit: LiveRace.Circuit
        let trackImageName: String
        let schedule: [Session]
    }

    let id = UUID()
    let name: String
    let series: String
    let date: Date
    var detail: Detail?

    static func == (lhs: UpcomingRace, rhs: UpcomingRace) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    static let spa = UpcomingRace(
        name: "24 Hours of Spa",
        series: "GTWC",
        date: makeDate(month: 6, day: 27, hour: 10, minute: 30),
        detail: Detail(
            seriesName: "GT World Challenge",
            eventName: "CrowdStrike 24 Hours of Spa",
            circuit: LiveRace.Circuit(name: "Spa-Francorchamps", length: "7.004km", turns: 19, country: "Belgium"),
            trackImageName: "Spa",
            schedule: [
                Session(name: "Qualifying", time: "Thu • 7:30 PM"),
                Session(name: "Superpole", time: "Fri • 8:00 PM"),
                Session(name: "Race start", time: "Sat • 4:30 PM", isMainEvent: true)
            ]
        )
    )

    static let imola = UpcomingRace(
        name: "6 Hours of Imola",
        series: "WEC",
        date: makeDate(month: 6, day: 22, hour: 11, minute: 0),
        detail: Detail(
            seriesName: "FIA World Endurance Championship",
            eventName: "6 Hours of Imola",
            circuit: LiveRace.Circuit(name: "Autodromo Internazionale Enzo e Dino Ferrari", length: "4.909km", turns: 19, country: "Italy"),
            trackImageName: "Imola",
            schedule: [
                Session(name: "LMGT3 Qualifying", time: "Sat • 8:30 AM"),
                Session(name: "LMGT3 Hyperpole", time: "Sat • 8:50 AM"),
                Session(name: "Hypercar Qualifying", time: "Sat • 9:10 AM"),
                Session(name: "Hypercar Hyperpole", time: "Sat • 9:30 AM"),
                Session(name: "Race start", time: "Sun • 7:00 AM", isMainEvent: true)
            ]
        )
    )

    static let samples: [UpcomingRace] = [
        imola,
        spa,
        UpcomingRace(name: "Austrian Grand Prix", series: "F1", date: makeDate(month: 6, day: 28, hour: 9, minute: 0))
    ]

    private static func makeDate(month: Int, day: Int, hour: Int, minute: Int) -> Date {
        let components = DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
        return Calendar.current.date(from: components) ?? .now
    }
}

#Preview("Light") {
    HomeView()
}

#Preview("Dark") {
    HomeView()
        .preferredColorScheme(.dark)
}
