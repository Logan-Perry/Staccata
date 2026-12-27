//
//  LiveBar.swift
//  Staccata
//

import SwiftUI

/// The strip above the tab bar, or beside the small one, with every race that is live. It never says who leads,
/// so it is safe for people who hide results.
struct LiveBar: View {
    let motion: LiveBarMotion
    @Environment(AppModel.self) private var app
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    private var isInline: Bool { placement == .inline }

    var body: some View {
        let races = LiveBarRaces(app.liveWeekends)
        HStack(spacing: 0) {
            Chip(text: "LIVE", isLive: true, height: 22)
                .padding(.leading, isInline ? 10 : 14)
                .accessibilityHidden(true)
            ForEach(races.shown) { weekend in
                if weekend != races.shown.first { divider }
                if let live = app.live.snapshot(weekend.id) { part(weekend, live) }
            }
            if races.more > 0 {
                divider
                moreButton(races.more)
            }
        }
        .frame(maxHeight: .infinity)
        // The system gives this strip a fixed height, so larger text shows in the middle of the screen on a long press.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .background { LiveBarAnchor(motion: motion).accessibilityHidden(true) }
        .onChange(of: isInline, initial: true) { app.shell.isTabBarSmall = isInline }
    }

    private var divider: some View {
        Rectangle().fill(Color(.hairline)).frame(width: 1).accessibilityHidden(true)
    }

    private func part(_ weekend: RaceWeekend, _ live: LiveSnapshot) -> some View {
        Button {
            app.shell.push(.liveRace(weekendID: weekend.id))
        } label: {
            HStack(spacing: 8) {
                if !isInline {
                    CircuitPicture(name: weekend.circuitImage, series: weekend.series, width: 44, fallbackRadius: 8)
                        // Comes in once the name has moved aside, and is gone before it moves back.
                        .transition(.asymmetric(
                            insertion: .opacity.animation(.easeOut(duration: 0.2).delay(0.2)),
                            removal: .opacity.animation(.linear(duration: 0.05))
                        ))
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text(weekend.spokenName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(.ink))
                    Text(live.progressValue)
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(Color(.inkSecondary))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
            .padding(.leading, isInline ? 14 : 12)
            .padding(.trailing, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(weekend.spokenName) is live, \(live.spokenProgress)")
        .accessibilityHint("Opens the live race")
        .accessibilityShowsLargeContentViewer { Text("\(weekend.spokenName), \(live.progressValue)") }
    }

    private func moreButton(_ count: Int) -> some View {
        Button {
            app.shell.push(.weekend(RaceWeek.monday(of: app.now)))
        } label: {
            Text("+\(count)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(.ink))
                .padding(.horizontal, 14)
                .frame(minWidth: 44, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(count) more live \(count == 1 ? "race" : "races")")
        .accessibilityHint("Opens the weekend")
        .accessibilityShowsLargeContentViewer { Text("+\(count)") }
    }
}

/// Two races fit in the bar. With more, the last part says how many are left.
struct LiveBarRaces {
    let shown: [RaceWeekend]
    let more: Int

    init(_ live: [RaceWeekend]) {
        shown = Array(live.prefix(2))
        more = max(0, live.count - 2)
    }
}
