//
//  LivePanels.swift
//  Staccata
//

import SwiftUI

/// Order, Strategy and Updates under the circuit.
struct LivePanels: View {
    let weekend: RaceWeekend
    let live: LiveSnapshot
    @Binding var panel: LiveRaceView.Panel
    @Binding var openDriver: String?
    @Environment(AppModel.self) private var app

    private var panels: [LiveRaceView.Panel] { live.isLaps ? [.order, .strategy, .updates] : [.order, .updates] }
    private var privacyID: String { "live-\(weekend.id)" }

    var body: some View {
        let isHidden = app.privacy.hides(privacyID)
        VStack(alignment: .leading, spacing: 0) {
            Picker("Show", selection: $panel) {
                ForEach(panels, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .controlSize(.large)
            .sensoryFeedback(.selection, trigger: panel)
            .padding(.horizontal, Theme.margin)
            .padding(.top, 18)

            Group {
                switch panel {
                case .order: RunningOrder(live: live, openDriver: $openDriver)
                case .strategy: TyreStints(live: live)
                case .updates: RaceUpdates(updates: live.race.updates)
                }
            }
            .padding(.top, 10)
            .blur(radius: isHidden ? 18 : 0)
            .allowsHitTesting(!isHidden)
            .accessibilityHidden(isHidden)
            .overlay(alignment: .top) {
                if isHidden {
                    Button { app.privacy.reveal(privacyID) } label: { ShowPill(isOnPage: true) }
                        .buttonStyle(.pressable)
                        .accessibilityLabel("\(weekend.title), order hidden. Show")
                        .padding(.top, 90)
                }
            }
            .animation(.easeInOut(duration: 0.35), value: isHidden)
            .sensoryFeedback(.impact(weight: .light), trigger: isHidden) { _, isHidden in !isHidden }
        }
    }
}

/// Shows one hidden result.
struct ShowPill: View {
    /// The see-through black works on colored cards. On the page itself it needs more contrast.
    var isOnPage = false
    @Environment(\.colorScheme) private var colorScheme

    private var fill: Color {
        guard isOnPage else { return .black.opacity(0.34) }
        return colorScheme == .dark ? .white.opacity(0.22) : .black.opacity(0.62)
    }

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: "eye")
            Text("Show")
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .frame(minHeight: 36)
        .background(fill, in: .capsule)
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

private struct PanelTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.title3.bold())
            .foregroundStyle(Color(.ink))
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Order

private struct RunningOrder: View {
    let live: LiveSnapshot
    @Binding var openDriver: String?
    @State private var showsGapAhead = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SplitRow {
                PanelTitle(text: "Running order")
            } trailing: {
                Button {
                    showsGapAhead.toggle()
                } label: {
                    HStack(spacing: 6) {
                        Text(showsGapAhead ? "To Car Ahead" : "To Leader")
                        Image(systemName: "arrow.left.arrow.right").imageScale(.small)
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color(.brandAccent))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.selection, trigger: showsGapAhead)
                .accessibilityLabel("Change how gaps are shown")
                .accessibilityValue(showsGapAhead ? "To Car Ahead" : "To Leader")
            }
            .padding(.horizontal, Theme.textMargin)

            VStack(spacing: 0) {
                ForEach(Array(live.cars.enumerated()), id: \.element.id) { index, car in
                    let isOpen = openDriver == car.name
                    let followsOpen = index > 0 && openDriver == live.cars[index - 1].name
                    OrderRow(
                        car: car,
                        position: index + 1,
                        gap: gapText(index),
                        spokenGap: spokenGap(index),
                        lap: live.isLaps ? live.lap : nil,
                        isOpen: isOpen,
                        showsLine: index > 0 && !isOpen && !followsOpen
                    ) {
                        openDriver = isOpen ? nil : car.name
                    }
                }
            }
            .animation(reduceMotion ? nil : Theme.spring, value: live.cars.map(\.name))
            .animation(reduceMotion ? nil : Theme.spring, value: openDriver)
            .padding(4)
            .cardBackground(radius: 28)
            .padding(.horizontal, Theme.margin)
        }
    }

    private func gap(_ index: Int) -> Double {
        let gap = live.cars[index].gap
        return showsGapAhead ? gap - live.cars[index - 1].gap : gap
    }

    private func gapText(_ index: Int) -> String {
        index == 0 ? "Leader" : GapText.gap(gap(index))
    }

    private func spokenGap(_ index: Int) -> String {
        guard index > 0 else { return "leader" }
        let seconds = (gap(index) * 10).rounded() / 10
        return "\(seconds.formatted()) seconds behind \(showsGapAhead ? "the car ahead" : "the leader")"
    }
}

private struct OrderRow: View {
    let car: LiveCar
    let position: Int
    let gap: String
    let spokenGap: String
    /// `nil` in a time race, where rows do not open and have no tyres.
    let lap: Int?
    let isOpen: Bool
    let showsLine: Bool
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if let lap {
            Button(action: action) { content(lap: lap) }
                .buttonStyle(.pressable)
                .accessibilityLabel(spokenText(lap: lap))
                .accessibilityAddTraits(isOpen ? .isSelected : [])
                .accessibilityHint(isOpen ? "Closes lap times" : "Shows lap times")
        } else {
            content(lap: nil)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spokenText(lap: nil))
        }
    }

    private func content(lap: Int?) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 0) {
                Text("\(position)")
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .padding(.trailing, 8)
                    .frame(minWidth: 40, alignment: .leading)
                VStack(alignment: .leading, spacing: 2) {
                    Text(car.name).font(.headline)
                    Text(car.team)
                        .font(.footnote)
                        .foregroundStyle(Color(.inkSecondary))
                    if typeSize.isAccessibilitySize { gapLabel }
                }
                Spacer(minLength: 8)
                if !typeSize.isAccessibilitySize { gapLabel }
                if let lap, let tyre = car.tyre(onLap: lap) {
                    TyreBadge(tyre: tyre).padding(.leading, 14)
                }
            }
            if isOpen, let lap { stats(lap: lap) }
        }
        .foregroundStyle(Color(.ink))
        .padding(.leading, 16)
        .padding(.trailing, 14)
        .padding(.vertical, isOpen ? 12 : 4)
        .frame(maxWidth: .infinity, minHeight: isOpen ? 124 : 60, alignment: .leading)
        .background(isOpen ? Color(.surfaceFill) : .clear, in: RoundedRectangle.card(24))
        .overlay(alignment: .top) {
            if showsLine { Hairline().padding(.leading, 56).padding(.trailing, 14) }
        }
    }

    private var gapLabel: some View {
        Text(gap)
            .font(.body.weight(.medium))
            .monospacedDigit()
    }

    private func stats(lap: Int) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 0))
        return layout {
            stat(car.lastLap ?? "", "Last lap")
            stat(car.bestLap ?? "", "Best lap")
            stat("\(car.tyreAge(onLap: lap)) laps", "Tyre age")
        }
        .padding(.leading, typeSize.isAccessibilitySize ? 0 : 40)
        .transition(.opacity)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value).font(.headline).monospacedDigit()
            Text(label).font(.footnote).foregroundStyle(Color(.inkSecondary))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func spokenText(lap: Int?) -> String {
        var text = "Position \(position), \(car.name), \(car.team), \(spokenGap)"
        guard let lap else { return text }
        if let tyre = car.tyre(onLap: lap) { text += ", on \(tyre.name) tyres" }
        if isOpen {
            text += ". Last lap \(car.lastLap ?? "unknown"), best lap \(car.bestLap ?? "unknown"), tyre age \(car.tyreAge(onLap: lap)) laps"
        }
        return text
    }
}

// MARK: - Strategy

private struct TyreStints: View {
    let live: LiveSnapshot
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Only the tyres in use, in the order they appear.
    private var tyres: [Tyre] {
        var seen: [Tyre] = []
        for tyre in live.cars.flatMap({ [$0.startTyre, $0.secondTyre] }).compactMap(\.self) where !seen.contains(tyre) {
            seen.append(tyre)
        }
        return seen
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack { PanelTitle(text: "Tyre stints"); Spacer(); key }
                VStack(alignment: .leading, spacing: 8) { PanelTitle(text: "Tyre stints"); key }
            }
            .frame(minHeight: 44)
            .padding(.horizontal, Theme.textMargin)

            VStack(spacing: 0) {
                ForEach(live.cars) { car in
                    let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 0))
                    layout {
                        Text(car.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(.ink))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(width: typeSize.isAccessibilitySize ? nil : 96, alignment: .leading)
                        StintTrack(car: car, lap: live.lap, totalLaps: live.totalLaps)
                    }
                    .frame(minHeight: 44)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(spokenText(car))
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, typeSize.isAccessibilitySize ? 16 : 10)
            .cardBackground(radius: 28)
            .padding(.horizontal, Theme.margin)

            Text("The number is the lap each driver stopped on.")
                .font(.footnote)
                .foregroundStyle(Color(.inkSecondary))
                .padding(.horizontal, Theme.textMargin)
                .padding(.top, 4)
        }
    }

    private var key: some View {
        HStack(spacing: 16) {
            ForEach(tyres, id: \.self) { tyre in
                HStack(spacing: 7) {
                    Circle().fill(tyre.color).frame(width: 12, height: 12)
                    Text("\(tyre.rawValue) is \(tyre.name)")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color(.inkSecondary))
                }
                .fixedSize()
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func spokenText(_ car: LiveCar) -> String {
        let start = car.startTyre?.name ?? "unknown"
        guard let stopLap = car.stopLap, live.lap >= stopLap, let second = car.secondTyre else {
            return "\(car.name), \(start) tyres since the start"
        }
        return "\(car.name), \(start) tyres until lap \(stopLap), then \(second.name)"
    }
}

private struct StintTrack: View {
    let car: LiveCar
    let lap: Int
    let totalLaps: Int

    var body: some View {
        GeometryReader { proxy in
            let perLap = proxy.size.width / CGFloat(max(totalLaps, 1))
            let stop = car.stopLap.flatMap { $0 <= lap ? $0 : nil }
            HStack(spacing: 2) {
                if let tyre = car.startTyre {
                    stint(tyre, stopLap: stop, width: CGFloat(stop ?? lap) * perLap, leading: 9)
                }
                if let stop, let tyre = car.secondTyre {
                    stint(tyre, stopLap: nil, width: max(0, CGFloat(lap - stop) * perLap - 2), leading: 7)
                }
            }
        }
        .frame(height: 24)
        .background(Color(.surfaceFill))
        .clipShape(.capsule)
        .motion(Theme.spring, value: lap)
    }

    private func stint(_ tyre: Tyre, stopLap: Int?, width: CGFloat, leading: CGFloat) -> some View {
        tyre.color
            .frame(width: width)
            .overlay {
                HStack(spacing: 0) {
                    Text(tyre.rawValue).fixedSize()
                    Spacer(minLength: 0)
                    if let stopLap { Text("\(stopLap)") }
                }
                .font(.footnote.bold())
                .monospacedDigit()
                // Letters have to fit a track with a fixed height.
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .foregroundStyle(tyre == .soft ? .white : Color(.onGold))
                .padding(.leading, leading)
                .padding(.trailing, stopLap == nil ? 0 : 7)
                .opacity(width > 16 ? 1 : 0)
            }
    }
}

// MARK: - Updates

private struct RaceUpdates: View {
    let updates: [LiveUpdate]
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var timeWidth = 56.0

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            PanelTitle(text: "What happened")
                .frame(minHeight: 44)
                .padding(.horizontal, Theme.textMargin)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(updates) { update in
                    let layout = typeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
                        : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 14))
                    layout {
                        Text(update.when)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(.inkSecondary))
                            .fixedSize()
                            .frame(minWidth: typeSize.isAccessibilitySize ? nil : timeWidth, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(update.title)
                                .font(.headline)
                                .foregroundStyle(Color(.ink))
                            Text(update.detail)
                                .font(.subheadline)
                                .foregroundStyle(Color(.inkSecondary))
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 15)
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 18)
            .padding(.vertical, 4)
            .cardBackground(radius: 28)
            .padding(.horizontal, Theme.margin)
        }
    }
}
