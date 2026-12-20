//
//  UpcomingRaceView.swift
//  Staccata
//
//  Created by Logan Perry on 10/19/26.
//

import SwiftUI

struct UpcomingRaceView: View {
    let race: UpcomingRace
    let detail: UpcomingRace.Detail

    @State private var showsTrackTime = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                OverviewCard(detail: detail)

                // At accessibility text sizes the toggle moves under the title so neither wraps mid-word.
                let headerLayout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                    : AnyLayout(HStackLayout())
                headerLayout {
                    Text("Schedule")
                        .font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)

                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer()
                    }

                    Toggle("Track time", isOn: $showsTrackTime)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .tint(.red)
                        .fixedSize()
                }
                .padding(.top, 16)

                ScheduleCard(
                    sessions: detail.schedule,
                    timeZone: showsTrackTime ? detail.trackTimeZone : UpcomingRace.localTimeZone
                )
                .animation(.default, value: showsTrackTime)

                // Side by side normally; stacked at accessibility text sizes so the labels don't truncate.
                let buttonLayout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(spacing: 12))
                    : AnyLayout(HStackLayout(spacing: 12))
                buttonLayout {
                    Button {
                        // Not wired up yet.
                    } label: {
                        Text("Remind me")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.red)

                    Button {
                        // Not wired up yet.
                    } label: {
                        Text("Add to calendar")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                }
                .controlSize(.extraLarge)
                .padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Color(.systemBackground))
        .navigationTitle(race.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Overview Card

private struct OverviewCard: View {
    let detail: UpcomingRace.Detail

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text(detail.seriesName)
                    .font(.headline.weight(.regular))
                    .foregroundStyle(.secondary)
                Text(detail.eventName)
                    .font(.headline.weight(.regular))
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)

            // Re-renders at the start of every minute so the countdown stays current.
            TimelineView(.everyMinute) { context in
                let countdown = WeeklyCountdown(at: context.date)
                HStack(alignment: .top, spacing: 8) {
                    CountdownTile(value: countdown.days, label: "Days")
                    CountdownSeparator()
                    CountdownTile(value: countdown.hours, label: "Hours")
                    CountdownSeparator()
                    CountdownTile(value: countdown.minutes, label: "Minutes")
                }
                .contentTransition(.numericText(countsDown: true))
                .animation(.default, value: countdown)
            }
            // The three tiles must fit across the narrowest iPhone, so they stop growing here.
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 20)
            .padding(.vertical, 16)

            Divider()

            HStack(spacing: 20) {
                Group {
                    if UIImage(named: detail.trackImageName) != nil {
                        Image(detail.trackImageName)
                            .resizable()
                            .scaledToFit()
                    } else {
                        // Placeholder until the track artwork is added to the asset catalog.
                        Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                            .font(.system(size: 40))
                    }
                }
                .foregroundStyle(.primary)
                .frame(width: 90, height: 64)
                .accessibilityLabel("\(detail.circuit.name) layout")

                VStack(alignment: .leading, spacing: 2) {
                    Text(detail.circuit.name)
                        .font(.headline.weight(.regular))
                        // Long names shrink slightly to stay on two lines; short names are unaffected.
                        // At accessibility text sizes they wrap freely instead of being cut off.
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                        .minimumScaleFactor(0.85)
                    Text("\(detail.circuit.length) • \(detail.circuit.turns) turns • \(detail.circuit.country)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

/// A placeholder countdown that runs from 7 days down to zero, then starts over at 7 days.
/// Every launch shares the same fixed starting point, so the time doesn't reset when the app reopens.
private struct WeeklyCountdown: Equatable {
    let days: Int
    let hours: Int
    let minutes: Int

    private static let cycleLength: TimeInterval = 7 * 24 * 60 * 60
    private static let cycleStart = Date(timeIntervalSinceReferenceDate: 0)

    init(at date: Date) {
        let elapsed = date.timeIntervalSince(Self.cycleStart)
            .truncatingRemainder(dividingBy: Self.cycleLength)
        let totalMinutes = Int((Self.cycleLength - elapsed) / 60)
        days = totalMinutes / (24 * 60)
        hours = (totalMinutes / 60) % 24
        minutes = totalMinutes % 60
    }
}

private struct CountdownTile: View {
    let value: Int
    let label: String

    @Environment(\.colorScheme) private var colorScheme
    @ScaledMetric(relativeTo: .largeTitle) private var digitSize: CGFloat = 40
    @ScaledMetric(relativeTo: .largeTitle) private var tileSize: CGFloat = 84

    var body: some View {
        VStack(spacing: 8) {
            Text(value, format: .number.precision(.integerLength(2)))
                .font(.system(size: digitSize, weight: .light))
                .monospacedDigit()
                .frame(width: tileSize, height: tileSize)
                // Same raised style as the date badges on the home page.
                .background(Color(.tertiarySystemBackground), in: .rect(cornerRadius: 26))
                .overlay {
                    RoundedRectangle(cornerRadius: 26)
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

            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize()
        }
        .accessibilityElement(children: .combine)
    }
}

private struct CountdownSeparator: View {
    @ScaledMetric(relativeTo: .largeTitle) private var tileSize: CGFloat = 84

    var body: some View {
        Text(":")
            .font(.title2)
            .frame(height: tileSize)
            .accessibilityHidden(true)
    }
}

// MARK: - Schedule Card

private struct ScheduleCard: View {
    let sessions: [UpcomingRace.Session]
    /// The time zone the session times are shown in.
    let timeZone: TimeZone

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Formats a session start like "Fri • 7:30 AM" in the selected time zone.
    private func formattedTime(_ date: Date) -> String {
        var weekday = Date.FormatStyle.dateTime.weekday(.abbreviated)
        weekday.timeZone = timeZone
        var time = Date.FormatStyle.dateTime.hour().minute()
        time.timeZone = timeZone
        return "\(date.formatted(weekday)) • \(date.formatted(time))"
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(sessions) { session in
                let layout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                    : AnyLayout(HStackLayout())
                layout {
                    Text(session.name)
                        .fontWeight(session.isMainEvent ? .semibold : .regular)
                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer(minLength: 0)
                    }
                    Text(formattedTime(session.date))
                        .fontWeight(session.isMainEvent ? .semibold : .regular)
                        .foregroundStyle(session.isMainEvent ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                        .contentTransition(.numericText())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 14)
                .accessibilityElement(children: .combine)

                if session.id != sessions.last?.id {
                    Divider()
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 4)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
    }
}

#Preview("Light") {
    NavigationStack {
        UpcomingRaceView(race: .spa, detail: UpcomingRace.spa.detail!)
    }
}

#Preview("Dark") {
    NavigationStack {
        UpcomingRaceView(race: .spa, detail: UpcomingRace.spa.detail!)
    }
    .preferredColorScheme(.dark)
}

#Preview("Imola") {
    NavigationStack {
        UpcomingRaceView(race: .imola, detail: UpcomingRace.imola.detail!)
    }
}

#Preview("Austria") {
    NavigationStack {
        UpcomingRaceView(race: .austria, detail: UpcomingRace.austria.detail!)
    }
}
