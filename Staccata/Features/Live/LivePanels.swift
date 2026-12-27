//
//  LivePanels.swift
//  Staccata
//

import SwiftUI

// MARK: - Leaderboard

/// The first three cars, and everyone else after a tap. In a lap race a row opens to show its lap times.
struct LiveLeaderboard: View {
    let live: LiveSnapshot
    let isHidden: Bool
    @Binding var openDriver: String?
    @State private var showsAll = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let count = showsAll ? live.cars.count : 3
        VStack(spacing: 0) {
            ForEach(Array(live.cars.prefix(count).enumerated()), id: \.element.id) { index, car in
                OrderRow(
                    car: car,
                    position: index + 1,
                    words: LiveWords.of(index, in: live.cars, lap: live.lap),
                    lap: live.isLaps ? live.lap : nil,
                    isOpen: openDriver == car.name && !isHidden,
                    isHidden: isHidden
                ) {
                    openDriver = openDriver == car.name ? nil : car.name
                }
            }
            if live.cars.count > 3 {
                ShowAllButton(title: "All \(live.cars.count) cars", isOpen: showsAll) { showsAll.toggle() }
            }
        }
        .animation(reduceMotion ? nil : Theme.spring, value: live.cars.map(\.name))
        .animation(reduceMotion ? nil : Theme.spring, value: openDriver)
        .animation(reduceMotion ? nil : Theme.spring, value: showsAll)
        .padding(.horizontal, Theme.textMargin)
    }
}

private struct OrderRow: View {
    let car: LiveCar
    let position: Int
    let words: LiveWords
    /// `nil` in a time race, where rows do not open and have no tyres.
    let lap: Int?
    let isOpen: Bool
    let isHidden: Bool
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let lap, !isHidden {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 4) {
                    row
                    if isOpen { stats(lap: lap) }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(spokenText(lap: lap))
            .accessibilityAddTraits(isOpen ? .isSelected : [])
            .accessibilityHint(isOpen ? "Closes lap times" : "Shows lap times")
        } else {
            row
        }
    }

    private var row: some View {
        ListRow(
            name: car.name, detail: car.team, tyre: lap.flatMap { car.tyre(onLap: $0) },
            value: position == 1 ? "Leader" : GapText.gap(car.gap), valueDetail: isHidden ? nil : words.rawValue,
            showsLine: position > 1, isHidden: isHidden, spoken: spokenText(lap: lap)
        ) {
            PositionBall(position: position)
        }
    }

    private func stats(lap: Int) -> some View {
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 0))
        return layout {
            stat(car.lastLap ?? "", "Last lap")
            stat(car.bestLap ?? "", "Best lap")
            stat("\(car.tyreAge(onLap: lap)) laps", "Tire age")
        }
        .padding(.leading, isLarge ? 0 : 42)
        .padding(.bottom, 14)
        .transition(.opacity)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value).font(.headline).monospacedDigit().foregroundStyle(Color(.ink))
            Text(label).font(.subheadline).foregroundStyle(Color(.inkSecondary))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func spokenText(lap: Int?) -> String {
        if isHidden { return "Position \(position), hidden" }
        let gap = position == 1 ? "leader" : "\(((car.gap * 10).rounded() / 10).formatted()) seconds behind the leader"
        var text = "Position \(position), \(car.name), \(car.team), \(gap), \(words.rawValue.lowercased())"
        guard let lap else { return text }
        if let tyre = car.tyre(onLap: lap) { text += ", on \(tyre.name) tires" }
        if isOpen {
            text += ". Last lap \(car.lastLap ?? "unknown"), best lap \(car.bestLap ?? "unknown"), tire age \(car.tyreAge(onLap: lap)) laps"
        }
        return text
    }
}

// MARK: - Right now

extension LiveSnapshot {
    /// The leader's tires and last lap, and the chance of rain. Only what is in the data.
    func rightNow(weather: RaceWeather?) -> [SmallFact] {
        var facts: [SmallFact] = []
        if isLaps, let leader {
            if let tyre = leader.tyre(onLap: lap) {
                let age = leader.tyreAge(onLap: lap)
                facts.append(SmallFact(
                    symbol: "circle.circle", label: "\(leader.name)’s tires",
                    value: age == 1 ? "1 lap old" : "\(age) laps old", detail: "On \(tyre.name) tires"
                ))
            }
            if let last = leader.lastLap {
                facts.append(SmallFact(
                    symbol: "stopwatch", label: "\(leader.name)’s last lap", value: last, detail: leader.bestLap.map { "Best lap \($0)" }
                ))
            }
        }
        if let rain = weather?.rainPercent.max() {
            facts.append(SmallFact(
                symbol: "cloud.rain", label: "Rain", value: "\(Int(rain))%", detail: rain < RaceWeather.likely ? "Unlikely" : "Likely"
            ))
        }
        return facts
    }
}
