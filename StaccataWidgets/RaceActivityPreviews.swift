//
//  RaceActivityPreviews.swift
//  StaccataWidgets
//

#if DEBUG
import SwiftUI
import WidgetKit

extension ActivityRace {
    /// A race from the sample, at a moment in the loop.
    static func sample(_ mode: LiveRace.Mode = .laps, at seconds: Double, isHidden: Bool = false) -> ActivityRace {
        let start = Date.now.addingTimeInterval(-seconds)
        let file: LiveFile? = try? BundledJSON.load("live")
        let races = file?.races ?? []
        let moment = SampleLoop(start: start, race: races.first { $0.mode == .laps }).moment(at: .now)
        guard let race = races.first(where: { $0.mode == mode }) else { fatalError("live.json is missing") }
        let live = race.snapshot(at: moment)
        let isLaps = mode == .laps
        let phase: Phase = switch moment.phase {
        case .countdown(let until): isLaps ? .countdown(until: until) : .racing
        case .racing: .racing
        case .finished: .finished
        }
        return ActivityRace(
            id: race.weekendId, name: isLaps ? "Austria" : "Spa", title: isLaps ? "Austrian Grand Prix" : "24 Hours of Spa",
            series: isLaps ? .f1 : .gtwc, circuitImage: isLaps ? "circuit-austria" : "circuit-spa", phase: phase,
            lap: isLaps ? live.lap : nil, totalLaps: live.totalLaps, minutesLeft: live.minutesLeft, done: live.done,
            isSafetyCar: isLaps && moment.isSafetyCar, isHidden: isHidden,
            top: isHidden ? [] : live.cars.prefix(3).map { Car(name: $0.name, gap: $0.gap) }
        )
    }

    static func both(at seconds: Double, isHidden: Bool = false) -> [ActivityRace] {
        [sample(at: seconds, isHidden: isHidden), sample(.time, at: seconds, isHidden: isHidden)]
    }
}

#Preview("Lock Screen", as: .content, using: RaceActivityAttributes()) {
    RaceActivityWidget()
} contentStates: {
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 5))
    RaceActivityAttributes.ContentState(races: [.sample(at: 31)])
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 31))
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 127))
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 515))
    RaceActivityAttributes.ContentState(races: [.sample(at: 31, isHidden: true)])
}

#Preview("Expanded", as: .dynamicIsland(.expanded), using: RaceActivityAttributes()) {
    RaceActivityWidget()
} contentStates: {
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 31))
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 127))
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 5))
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 515))
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 31, isHidden: true))
}

#Preview("Compact", as: .dynamicIsland(.compact), using: RaceActivityAttributes()) {
    RaceActivityWidget()
} contentStates: {
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 31))
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 5))
    RaceActivityAttributes.ContentState(races: [.sample(.time, at: 31)])
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 127))
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 31, isHidden: true))
}

#Preview("Minimal", as: .dynamicIsland(.minimal), using: RaceActivityAttributes()) {
    RaceActivityWidget()
} contentStates: {
    RaceActivityAttributes.ContentState(races: ActivityRace.both(at: 31))
}
#endif
