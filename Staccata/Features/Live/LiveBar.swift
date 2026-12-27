//
//  LiveBar.swift
//  Staccata
//

import SwiftUI

/// The strip above the tab bar while a race is live.
struct LiveBar: View {
    @Environment(AppModel.self) private var app
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    private var isInline: Bool { placement == .inline }

    var body: some View {
        if let weekend = app.liveWeekends.first, let live = app.live.snapshot(weekend.id) {
            Button {
                app.shell.push(.liveRace(weekendID: weekend.id))
            } label: {
                HStack(spacing: isInline ? 8 : 14) {
                    CircuitPicture(name: weekend.circuitImage, series: weekend.series, width: isInline ? 40 : 58, fallbackRadius: 10)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(weekend.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(.ink))
                        Text(isInline ? live.progress : live.summary(hidingLeader: app.privacy.hidesLive))
                            .font(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(Color(.inkSecondary))
                    }
                    .lineLimit(1)
                    Spacer(minLength: 4)
                    if !isInline { LiveDot().padding(.trailing, 4) }
                }
                .padding(.horizontal, isInline ? 10 : 12)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // The system gives this strip a fixed height.
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Opens the live race")
            .onChange(of: isInline, initial: true) { app.shell.isTabBarSmall = isInline }
        }
    }
}
