//
//  StaccataWidgetsBundle.swift
//  StaccataWidgets
//

import SwiftUI
import WidgetKit

@main
struct StaccataWidgetsBundle: WidgetBundle {
    var body: some Widget {
        RacesTodayWidget()
        NextRaceWidget()
        ComingUpWidget()
        LastResultWidget()
        StandingsWidget()
        HelmetWidget()
        RaceActivityWidget()
    }
}
