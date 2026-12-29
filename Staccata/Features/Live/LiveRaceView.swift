//
//  LiveRaceView.swift
//  Staccata
//

import SwiftUI

/// A race that is on now, counted in laps or in time.
struct LiveRaceView: View {
    enum Panel: String, CaseIterable {
        case leaderboard = "Leaderboard"
        case updates = "Updates"
    }

    let weekend: RaceWeekend
    @State private var panel: Panel
    @State private var openDriver: String?
    @Environment(AppModel.self) private var app

    init(weekend: RaceWeekend, panel: Panel = .leaderboard, openDriver: String? = nil) {
        self.weekend = weekend
        _panel = State(initialValue: panel)
        _openDriver = State(initialValue: openDriver)
    }

    private var isPro: Bool { app.plan.isPro }

    var body: some View {
        if let live = app.live.snapshot(weekend.id) {
            page(live)
        } else {
            ContentUnavailableView("This race is not live", systemImage: "stopwatch")
        }
    }

    private func page(_ live: LiveSnapshot) -> some View {
        let isHidden = app.privacy.hidesLive(weekend.livePrivacyID)
        let track = weekend.venueShort ?? weekend.title
        return PanelPage(title: app.todayRace(weekend).title, half: 520) {
            TrackScene(
                weekend: weekend, showsCars: isPro, selected: isHidden ? nil : openDriver,
                label: isPro ? "\(track), \(live.cars.count) cars on track" : "Track, \(track)"
            )
        } buttons: {
            if isPro { AlertsButton(weekendID: weekend.id) }
            RaceShareLink(title: weekend.title, url: weekend.watch?.url)
        } content: {
            VStack(alignment: .leading, spacing: 0) {
                SegmentBar(segments: Panel.allCases.map { ($0, $0.rawValue) }, selection: $panel)
                    .padding(.horizontal, Theme.margin)
                    .padding(.top, 16)
                    .padding(.bottom, 8)
                order(live, isHidden: isHidden)
                    .animation(.easeInOut(duration: 0.35), value: isHidden)
                    .sensoryFeedback(.impact(weight: .light), trigger: isHidden) { _, isHidden in !isHidden }
                if let watch = weekend.watch {
                    // One filled button at a time: showing the order or trying Pro comes first.
                    WatchButton(link: watch, isMain: isPro && !isHidden).padding(.top, 14)
                }
                if !isHidden, let note = app.todayRace(weekend).note {
                    NoteCard(note: note, onPanel: true).padding(.top, 12)
                }
                let facts = live.rightNow(weather: app.library.detail(for: weekend.id)?.weather)
                if isPro, !isHidden, !facts.isEmpty {
                    SectionHeading(title: "Right now")
                    FactGrid(facts: facts)
                }
            }
        }
    }

    @ViewBuilder
    private func order(_ live: LiveSnapshot, isHidden: Bool) -> some View {
        if !isPro {
            FreePlanCard(live: live, panel: panel).padding(.top, 8)
        } else if panel == .leaderboard {
            LiveLeaderboard(live: live, isHidden: isHidden, openDriver: $openDriver)
        } else if isHidden {
            EmptyNote(text: "Updates can give away the order.").padding(.top, -28).padding(.bottom, 28)
        } else {
            MomentList(moments: live.race.updates.map { Moment(when: $0.when, title: $0.title, detail: $0.detail) })
        }
        if isHidden, isPro {
            Button { app.privacy.reveal(weekend.livePrivacyID) } label: {
                MainButtonLabel(title: "Show the Order", systemImage: "eye")
            }
            .buttonStyle(.pressable)
            .padding(.horizontal, Theme.margin)
            .padding(.top, 8)
        }
    }
}

// MARK: - Toolbar

private struct AlertsButton: View {
    let weekendID: String
    @Environment(AppModel.self) private var app

    var body: some View {
        let isOn = app.reminders.liveAlerts.contains(weekendID)
        Button {
            app.reminders.toggleLiveAlerts(weekendID)
        } label: {
            Image(systemName: isOn ? "bell.fill" : "bell")
                .fontWeight(.semibold)
                .foregroundStyle(Color(.ink))
        }
        .sensoryFeedback(.success, trigger: isOn) { _, isOn in isOn }
        .accessibilityLabel(isOn ? "Alerts on" : "Alert me about this race")
    }
}

struct RaceShareLink: View {
    let title: String
    let url: URL?
    var label = "Share this race"

    var body: some View {
        Group {
            if let url {
                ShareLink(item: url, subject: Text(title), message: Text(title)) { ShareIcon() }
            } else {
                ShareLink(item: title) { ShareIcon() }
            }
        }
        .accessibilityLabel(label)
    }
}

/// The share symbol, centered by eye. On its own it sits low, because its box weighs more than its arrow.
struct ShareIcon: View {
    var color = Color(.ink)

    var body: some View {
        Image(systemName: "square.and.arrow.up")
            .fontWeight(.semibold)
            .foregroundStyle(color)
            .offset(y: -1.5)
    }
}

// MARK: - Free plan

private struct FreePlanCard: View {
    let live: LiveSnapshot
    let panel: LiveRaceView.Panel
    @ScaledMetric(relativeTo: .headline) private var buttonWidth = 148.5
    @ScaledMetric(relativeTo: .subheadline) private var pitchWidth = 210.0
    @Environment(AppModel.self) private var app

    private var pitch: String {
        guard panel == .leaderboard else { return "Overtakes, pit stops and the safety car, as they happen." }
        guard live.isLaps else { return "Positions, gaps and tires for the \(live.minutesLeft) minutes still to come." }
        let laps = max(0, live.totalLaps - live.lap)
        return "Positions, gaps and tires for the \(laps) laps still to come."
    }

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 0) {
                LockBadge(size: 56)
                Text(panel == .leaderboard ? "See every car live" : "See every update live")
                    .font(.title2.bold())
                    .foregroundStyle(Color(.ink))
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 14)
                Text(pitch)
                    .font(.subheadline)
                    .foregroundStyle(Color(.inkSecondary))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: pitchWidth)
                    .padding(.top, 4)
                Button {
                    app.shell.push(.pro)
                } label: {
                    MainButtonLabel(title: "Try Pro Free")
                }
                .buttonStyle(.pressable)
                .frame(maxWidth: buttonWidth)
                .padding(.top, 17)
            }
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity, minHeight: 296)
            .background { MadeUpRows().padding(.horizontal, 20) }
            .clipShape(RoundedRectangle.card(34))
            .panelCard()

            Text("Race results stay free.")
                .font(.footnote)
                .foregroundStyle(Color(.inkSecondary))
        }
        .padding(.horizontal, Theme.margin)
    }
}

/// The lock on top of what only Pro shows.
struct LockBadge: View {
    let size: CGFloat

    var body: some View {
        Image(systemName: "lock")
            .font(.title2.weight(.medium))
            .foregroundStyle(Color(.ink))
            .dynamicTypeSize(...DynamicTypeSize.large)
            .frame(width: size, height: size)
            .background(Color(.surfaceFill), in: .circle)
            .accessibilityHidden(true)
    }
}

/// Blurred stand-ins for what only Pro shows, so no real timing can leak.
struct MadeUpRows: View {
    var count = 5
    /// `nil` takes an equal part of the space there is.
    var height: CGFloat? = 60
    var hasDetail = true
    private let nameWidths: [CGFloat] = [91, 58, 49, 52, 64]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(nameWidths.indices.prefix(count), id: \.self) { index in
                HStack(spacing: 0) {
                    Capsule().frame(width: 14, height: 18).frame(width: 40, alignment: .leading)
                    VStack(alignment: .leading, spacing: 8) {
                        Capsule().frame(width: nameWidths[index], height: 14)
                        if hasDetail { Capsule().opacity(0.5).frame(width: 48, height: 9) }
                    }
                    Spacer()
                    Capsule().frame(width: 50, height: 14)
                }
                .frame(height: height)
                .frame(maxHeight: height == nil ? .infinity : nil)
            }
        }
        .foregroundStyle(Color(.ink))
        .blur(radius: 9)
        .opacity(0.55)
        .accessibilityHidden(true)
    }
}

#if DEBUG
private let austria = Route.liveRace(weekendID: "f1-2026-austria")

#Preview("Laps, light") { PreviewApp(route: austria) }
#Preview("Laps, dark") { PreviewApp(route: austria).preferredColorScheme(.dark) }
#Preview("Endurance") { PreviewApp(route: .liveRace(weekendID: "gtwc-2026-spa-24h")) }
#Preview("Free plan") { PreviewApp(route: austria) { $0.plan.isPro = false } }
#Preview("Results hidden") { PreviewApp(route: austria) { $0.privacy.isHiding = true } }
#Preview("Largest text") { PreviewApp(route: austria).dynamicTypeSize(.accessibility5) }
#endif
