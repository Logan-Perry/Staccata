//
//  WidgetPreviews.swift
//  StaccataWidgets
//

#if DEBUG
import SwiftUI
import WidgetKit

#Preview("Today, small", as: .systemSmall) { RacesTodayWidget() } timelineProvider: { RaceProvider() }
#Preview("Today, medium", as: .systemMedium) { RacesTodayWidget() } timelineProvider: { RaceProvider() }
#Preview("Today, large", as: .systemLarge) { RacesTodayWidget() } timelineProvider: { RaceProvider() }
#Preview("Next, small", as: .systemSmall) { NextRaceWidget() } timelineProvider: { RaceProvider() }
#Preview("Next, medium", as: .systemMedium) { NextRaceWidget() } timelineProvider: { RaceProvider() }
#Preview("Coming up", as: .systemMedium) { ComingUpWidget() } timelineProvider: { RaceProvider() }
#Preview("Last result", as: .systemSmall) { LastResultWidget() } timelineProvider: { RaceProvider() }
#Preview("Helmet", as: .systemSmall) { HelmetWidget() } timelineProvider: { RaceProvider() }
#Preview("On now", as: .accessoryRectangular) { RacesTodayWidget() } timelineProvider: { RaceProvider() }
#Preview("On now, circle", as: .accessoryCircular) { RacesTodayWidget() } timelineProvider: { RaceProvider() }
#Preview("Next, lines", as: .accessoryRectangular) { NextRaceWidget() } timelineProvider: { RaceProvider() }
#Preview("Next, circle", as: .accessoryCircular) { NextRaceWidget() } timelineProvider: { RaceProvider() }
#Preview("Next, inline", as: .accessoryInline) { NextRaceWidget() } timelineProvider: { RaceProvider() }
#Preview("Standings", as: .systemSmall, using: PickSeriesIntent()) { StandingsWidget() } timelineProvider: { StandingsProvider() }
#endif
