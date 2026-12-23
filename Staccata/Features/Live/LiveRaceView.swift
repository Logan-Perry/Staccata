//
//  LiveRaceView.swift
//  Staccata
//

import SwiftUI

/// A race that is on now, counted in laps or in time.
struct LiveRaceView: View {
    enum Panel: String, CaseIterable {
        case order = "Order"
        case strategy = "Strategy"
        case updates = "Updates"
    }

    let weekend: RaceWeekend
    @State private var panel: Panel
    @State private var openDriver: String?
    @Environment(AppModel.self) private var app

    init(weekend: RaceWeekend, panel: Panel = .order, openDriver: String? = nil) {
        self.weekend = weekend
        _panel = State(initialValue: panel)
        _openDriver = State(initialValue: openDriver)
    }

    var body: some View {
        if let live = app.live.snapshot(weekend.id) {
            page(live)
        } else {
            ContentUnavailableView("This race is not live", systemImage: "stopwatch")
        }
    }

    private func page(_ live: LiveSnapshot) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header.zIndex(1)
                TrackIntro(weekend: weekend, dimsTrack: !app.plan.isPro, bottomTuck: weekend.circuitImage == nil ? -24 : 28) {
                    circuit(live)
                }
                    // The circuit tucks in under the text.
                    .padding(.top, weekend.circuitImage == nil ? 16 : -app.library.headerOverlap(forImage: weekend.circuitImage, preferred: 49))
                if app.plan.isPro {
                    progress(live)
                    watchRow.padding(.top, 17)
                    LivePanels(weekend: weekend, live: live, panel: $panel, openDriver: $openDriver)
                } else {
                    watchRow
                    FreePlanCard(live: live).padding(.top, 12)
                }
            }
            .padding(.bottom, 24)
            .pageBackground()
        }
        .background(Color(.appBackground))
        .scrolledTitle(weekend.shortTitle, subtitle: live.progress)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if app.plan.isPro { AlertsButton(weekendID: weekend.id) }
                RaceShareLink(title: weekend.title, url: weekend.watch?.url)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                LiveBadge()
                Text(weekend.series.label)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
            }
            Text(weekend.title)
                .font(.largeTitle.bold())
                .foregroundStyle(Color(.ink))
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 7)
            if let place = weekend.place {
                Text(place)
                    .font(.body)
                    .foregroundStyle(Color(.inkSecondary))
                    .padding(.top, 1)
            }
        }
        .padding(.horizontal, Theme.textMargin)
        .padding(.top, 4)
    }

    @ViewBuilder
    private func circuit(_ live: LiveSnapshot) -> some View {
        if app.plan.isPro, let image = weekend.circuitImage {
            CircuitWithCars(
                imageName: image,
                path: app.library.path(forImage: image),
                cars: live.cars,
                lapSeconds: live.race.lapSeconds,
                leaderFraction: live.race.leaderFraction,
                start: app.live.carStart,
                selected: openDriver,
                label: "\(weekend.venueShort ?? weekend.title), \(live.cars.count) cars on track"
            )
            .padding(.horizontal, -Theme.circuitBleed)
        } else {
            CircuitHero(name: weekend.circuitImage, series: weekend.series)
        }
    }

    private func progress(_ live: LiveSnapshot) -> some View {
        VStack(spacing: 10) {
            SplitRow(alignment: .firstTextBaseline) {
                Text(live.progress)
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
            } trailing: {
                Text(live.remaining)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color(.inkSecondary))
            }
            .monospacedDigit()
            ProgressTicks(done: live.ticksDone, total: live.tickCount, size: .page, label: live.progress)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Theme.textMargin)
    }

    @ViewBuilder
    private var watchRow: some View {
        if let watch = weekend.watch { WatchRow(link: watch) }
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
            Image(systemName: "bell")
                .fontWeight(.semibold)
                .foregroundStyle(isOn ? .white : Color(.ink))
                .frame(width: isOn ? 38 : nil, height: isOn ? 38 : nil)
                .background(isOn ? Color(.brandAccent) : .clear, in: .circle)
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
    @ScaledMetric(relativeTo: .headline) private var buttonWidth = 148.5
    @ScaledMetric(relativeTo: .subheadline) private var pitchWidth = 210.0
    @Environment(AppModel.self) private var app

    private var pitch: String {
        guard live.isLaps else { return "Positions, gaps and tyres for the \(live.minutesLeft) minutes still to come." }
        let laps = max(0, live.totalLaps - live.lap)
        return "Positions, gaps and tyres for the \(laps) laps still to come."
    }

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 0) {
                Image(systemName: "lock")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(Color(.ink))
                    .dynamicTypeSize(...DynamicTypeSize.large)
                    .frame(width: 56, height: 56)
                    .background(Color(.surfaceFill), in: .circle)
                    .accessibilityHidden(true)
                Text("See every car live")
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
                    app.shell.showsPro = true
                } label: {
                    MainButtonLabel(title: "Try Pro Free", height: 50)
                }
                .buttonStyle(.pressable)
                .frame(maxWidth: buttonWidth)
                .padding(.top, 17)
            }
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity, minHeight: 296)
            .background { MadeUpRows().blur(radius: 9).opacity(0.55).accessibilityHidden(true) }
            .clipShape(RoundedRectangle.card(30))
            .cardBackground(radius: 30)

            Text("Race results stay free.")
                .font(.footnote)
                .foregroundStyle(Color(.inkSecondary))
        }
        .padding(.horizontal, Theme.margin)
    }
}

/// Stand-ins behind the blur, so no real timing can leak.
private struct MadeUpRows: View {
    private let nameWidths: [CGFloat] = [91, 58, 49, 52, 64]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(nameWidths.indices, id: \.self) { index in
                HStack(spacing: 0) {
                    Capsule().frame(width: 14, height: 18).frame(width: 40, alignment: .leading)
                    VStack(alignment: .leading, spacing: 8) {
                        Capsule().frame(width: nameWidths[index], height: 14)
                        Capsule().opacity(0.5).frame(width: 48, height: 9)
                    }
                    Spacer()
                    Capsule().frame(width: 50, height: 14)
                }
                .frame(height: 60)
            }
        }
        .foregroundStyle(Color(.ink))
        .padding(.horizontal, 20)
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
