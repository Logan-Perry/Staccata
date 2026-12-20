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
                    .accessibilityAddTraits(.isHeader)

                NavigationLink {
                    LiveRaceView(race: .sample)
                } label: {
                    LiveRaceCard(race: .sample)
                }
                .buttonStyle(.plain)

                Button(action: onShowUpcoming) {
                    HStack(spacing: 6) {
                        Text("Upcoming Races")
                    }
                    .font(.title2.weight(.semibold))
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHint("Opens the calendar")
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

            ProfileButton()
        }
        .padding(.top, 8)
    }
}

// MARK: - Profile Button

/// The profile button in a glass circle, matching the Calendar header. The action is a placeholder for now.
private struct ProfileButton: View {
    var body: some View {
        Button {
            // TODO: Show profile
        } label: {
            Image(systemName: "person.fill")
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .accessibilityLabel("Profile")
        .font(.body.weight(.medium))
        .foregroundStyle(.primary)
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .circle)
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
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)

            Divider()

            HStack(spacing: 20) {
                ProgressView(value: Double(race.currentLap), total: Double(race.totalLaps))
                    .tint(.red)
                    .accessibilityHidden(true) // The text beside it says the same thing.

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
                .accessibilityHidden(true)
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

    // Scaled so the month and day inside the badge never clip at larger text sizes.
    @ScaledMetric(relativeTo: .title) private var badgeWidth: CGFloat = 60
    @ScaledMetric(relativeTo: .title) private var badgeHeight: CGFloat = 76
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
            .accessibilityHidden(true) // The date is read from the label below.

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
        // One VoiceOver stop per race, with the full date spoken.
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(race.date, format: .dateTime.weekday(.wide).month(.wide).day()))
    }
}

#Preview("Light") {
    HomeView()
}

#Preview("Dark") {
    HomeView()
        .preferredColorScheme(.dark)
}
