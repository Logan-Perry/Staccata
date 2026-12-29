//
//  SeriesStep.swift
//  Staccata
//

import SwiftUI

/// Every series to choose from.
struct SeriesChoice: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            OnboardingTitle(step: .series, title: "What do you follow?")
            VStack(spacing: 0) {
                ForEach(Series.allCases) { series in
                    if series != Series.allCases.first { Hairline() }
                    row(series)
                }
            }
            .padding(.horizontal, Theme.textMargin)
            .padding(.top, 10)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: app.settings.draft.picked)
    }

    private func row(_ series: Series) -> some View {
        let isPicked = app.settings.draft.picked.contains(series)
        return Button {
            withAnimation(Theme.spring) {
                if isPicked { app.settings.draft.picked.removeAll { $0 == series } } else { app.settings.draft.picked.append(series) }
            }
        } label: {
            HStack(spacing: 14) {
                SmallHelmet(series: series, width: 36)
                Text(series.label)
                    .font(.headline)
                    .foregroundStyle(Color(.ink))
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 8)
                Image(systemName: isPicked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 28, weight: isPicked ? .regular : .light))
                    .foregroundStyle(isPicked ? Color(.onMainButton) : Color(.inkTertiary), Color(.mainButton))
                    .contentTransition(.opacity)
            }
            .frame(minHeight: 51.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(series.label)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }
}

/// The helmets of the picked series on a starting grid. The first one is in front, on pole.
struct StartingGrid: View {
    let picked: [Series]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The top left corner of a helmet of 150 x 112, and its scale.
    private static let places: [(x: CGFloat, y: CGFloat, scale: CGFloat)] = [
        (50, 208, 1), (214, 192, 0.8), (90, 161, 0.72), (224, 143, 0.62), (122, 120, 0.55), (234, 104, 0.48)
    ]

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { canvas, _ in
                for place in Self.places {
                    let left = place.x - 5 * place.scale, right = left + 160 * place.scale, bottom = place.y + 113 * place.scale
                    let side = 15 * place.scale, lean = 3 * place.scale
                    let line = Path {
                        $0.move(to: CGPoint(x: left, y: bottom - side))
                        $0.addLine(to: CGPoint(x: left + lean, y: bottom))
                        $0.addLine(to: CGPoint(x: right - lean, y: bottom))
                        $0.addLine(to: CGPoint(x: right, y: bottom - side))
                    }
                    canvas.stroke(line, with: .color(Color(.inkTertiary).opacity(0.65)), style: StrokeStyle(lineWidth: 2 + place.scale, lineJoin: .round))
                }
            }
            ForEach(Array(picked.enumerated()), id: \.element) { index, series in
                if Self.places.indices.contains(index) {
                    let place = Self.places[index]
                    SeriesHelmet(series: series)
                        .frame(width: 150, height: 112)
                        .scaleEffect(place.scale, anchor: .topLeading)
                        .offset(x: place.x, y: place.y)
                        .zIndex(Double(-index))
                        .transition(reduceMotion ? .opacity : .offset(y: -46).combined(with: .opacity))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
