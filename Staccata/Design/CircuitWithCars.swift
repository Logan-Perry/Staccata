//
//  CircuitWithCars.swift
//  Staccata
//

import SwiftUI

/// A circuit picture with cars moving around it at a constant speed.
struct CircuitWithCars: View {
    let imageName: String
    /// Points along the track as fractions of the picture, an equal distance apart.
    let path: [CGPoint]
    /// Sorted by position.
    let cars: [LiveCar]
    let lapSeconds: Double
    let leaderFraction: Double
    /// When the cars started moving. Shared by every screen so they agree.
    let start: Date
    var selected: String?
    var big: CGFloat = 24
    var small: CGFloat = 10
    let label: String
    /// Set when a page can grow out of this picture.
    var trackKey: String?
    /// Width divided by height of the picture.
    var aspect: CGFloat = 4 / 3
    @Environment(\.pageTrackKey) private var pageTrackKey

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var isOnScreen = true
    /// Gaps shown before the last change, so cars ease to their new place and never jump.
    @State private var previousGaps: [String: Double] = [:]
    @State private var changedAt = Date.distantPast
    @State private var easeSeconds = Self.shortestEase

    private static let shortestEase = 1.5
    /// Just under a lap of the sample, so one change is over before the next.
    private static let longestEase = 11.0

    private var isPaused: Bool { reduceMotion || !isOnScreen || scenePhase == .background }

    var body: some View {
        TrackPicture(name: imageName, key: trackKey ?? pageTrackKey, aspect: aspect)
            .overlay {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: isPaused)) { context in
                    Canvas { canvas, size in
                        draw(at: context.date, in: &canvas, size: size)
                    }
                }
            }
            .onChange(of: cars) { old, new in
                let now = Date.now
                let shown = Dictionary(uniqueKeysWithValues: old.map { ($0.name, gap(of: $0, at: now)) })
                let change = new.map { abs($0.gap - (shown[$0.name] ?? $0.gap)) }.max() ?? 0
                previousGaps = shown
                // The safety car changes gaps by a lot. Cars take longer for that, or they would drive backwards.
                easeSeconds = min(Self.longestEase, max(Self.shortestEase, change * 1.5))
                changedAt = now
            }
            .onScrollVisibilityChange(threshold: 0.01) { isOnScreen = $0 }
            .onAppear { isOnScreen = true }
            .onDisappear { isOnScreen = false }
            .accessibilityElement()
            .accessibilityLabel(label)
    }

    private func gap(of car: LiveCar, at date: Date) -> Double {
        guard !reduceMotion, let previous = previousGaps[car.name] else { return car.gap }
        let progress = min(1, max(0, date.timeIntervalSince(changedAt) / easeSeconds))
        let eased = progress * progress * (3 - 2 * progress)
        return previous + (car.gap - previous) * eased
    }

    private func draw(at date: Date, in canvas: inout GraphicsContext, size: CGSize) {
        guard path.count > 1 else { return }
        let elapsed = reduceMotion ? 0 : date.timeIntervalSince(start)
        for (index, car) in cars.enumerated().reversed() where car.name != selected {
            draw(car, position: index + 1, date: date, elapsed: elapsed, in: &canvas, size: size)
        }
        if let index = cars.firstIndex(where: { $0.name == selected }) {
            draw(cars[index], position: index + 1, date: date, elapsed: elapsed, in: &canvas, size: size)
        }
    }

    private func draw(_ car: LiveCar, position: Int, date: Date, elapsed: Double, in canvas: inout GraphicsContext, size: CGSize) {
        let center = point(gap: gap(of: car, at: date), elapsed: elapsed, size: size)
        let isSelected = car.name == selected
        let hasNumber = isSelected || position <= 3
        let diameter = isSelected ? 24 : hasNumber ? big : small
        let disc = CGRect(x: center.x - diameter / 2, y: center.y - diameter / 2, width: diameter, height: diameter)

        canvas.drawLayer { layer in
            layer.addFilter(.shadow(color: .black.opacity(0.35), radius: 2.5, y: 1.5))
            if isSelected {
                layer.fill(Path(ellipseIn: disc.insetBy(dx: -2.5, dy: -2.5)), with: .color(.white))
            } else {
                layer.fill(Path(ellipseIn: disc), with: .color(.white))
            }
        }
        if isSelected {
            canvas.fill(Path(ellipseIn: disc), with: .color(.black))
        }
        if hasNumber {
            let number = Text("\(position)")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(isSelected ? Color.white : Color.black)
            canvas.draw(number, at: center)
        }
    }

    private func point(gap: Double, elapsed: Double, size: CGSize) -> CGPoint {
        var fraction = (leaderFraction + (elapsed - gap) / lapSeconds).truncatingRemainder(dividingBy: 1)
        if fraction < 0 { fraction += 1 }
        let raw = fraction * Double(path.count)
        let index = Int(raw) % path.count
        let rest = raw - raw.rounded(.down)
        let from = path[index]
        let to = path[(index + 1) % path.count]
        return CGPoint(
            x: (from.x + (to.x - from.x) * rest) * size.width,
            y: (from.y + (to.y - from.y) * rest) * size.height
        )
    }
}
