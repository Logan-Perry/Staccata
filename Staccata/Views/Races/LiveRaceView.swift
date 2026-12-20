//
//  LiveRaceView.swift
//  Staccata
//
//  Created by Logan Perry on 10/18/26.
//

import SwiftUI

struct LiveRaceView: View {
    let race: LiveRace

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Track")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)

                TrackCard(race: race)

                Text("Leaderboard")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 16)

                LeaderboardCard(standings: race.standings)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Color(.systemBackground))
        .navigationTitle(race.series)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(.red)
                        .frame(width: 16, height: 16)
                        .accessibilityHidden(true)
                    Text("Live")
                        .fontWeight(.semibold)
                        .foregroundStyle(.red)
                }
                .padding(.horizontal, 6)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

// MARK: - Track Card

private struct TrackCard: View {
    let race: LiveRace

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                Image("Suzuka")
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(.primary)
                    .frame(width: 116, height: 56)
                    .accessibilityLabel("\(race.circuit.name) layout")

                VStack(alignment: .leading, spacing: 2) {
                    Text(race.circuit.name)
                        .font(.headline.weight(.regular))
                    Text("\(race.circuit.length) • \(race.circuit.turns) turns • \(race.circuit.country)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            HStack {
                Text("Fastest Lap:")
                Spacer()
                Text("\(race.fastestLap.time) • \(race.fastestLap.driver)")
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)

            HStack(spacing: 20) {
                ProgressView(value: Double(race.currentLap), total: Double(race.totalLaps))
                    .tint(.red)
                    .accessibilityHidden(true) // The text beside it says the same thing.

                Text("Lap \(race.currentLap) of \(race.totalLaps)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

// MARK: - Leaderboard Card

private struct LeaderboardCard: View {
    let standings: [LiveRace.Standing]

    var body: some View {
        VStack(spacing: 20) {
            ForEach(standings) { standing in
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
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

#Preview("Light") {
    NavigationStack {
        LiveRaceView(race: .sample)
    }
}

#Preview("Dark") {
    NavigationStack {
        LiveRaceView(race: .sample)
    }
    .preferredColorScheme(.dark)
}
