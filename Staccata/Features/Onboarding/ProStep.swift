//
//  ProStep.swift
//  Staccata
//

import SwiftUI

/// What Pro adds and costs. The same parts as on its page in the app.
struct ProOffer: View {
    @State private var billing = ProBilling.yearly
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            OnboardingTitle(step: .pro, title: "Every lap, live", detail: "Staccata is free. Pro adds these three.", top: 15, spacing: 2)
            ProBenefits(spacing: 6).padding(.top, 9)
            ProPlans(billing: $billing, height: 94).padding(.top, 12)
            Text("7 days free, then \(billing.price). Cancel anytime.")
                .font(.footnote)
                .foregroundStyle(Color(.inkSecondary))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Theme.textMargin)
                .padding(.top, 11)
            if typeSize.isAccessibilitySize { OnboardingLegalLinks().padding(.vertical, 8) }
        }
        .sensoryFeedback(.selection, trigger: billing)
    }
}

/// Apple wants these where something is sold.
struct OnboardingLegalLinks: View {
    @State private var showsPurchaseNote = false
    @State private var page: InfoPage?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
        layout {
            link("Restore Purchases") { showsPurchaseNote = true }
            link("Terms") { page = .terms }
            link("Privacy") { page = .privacy }
        }
        .purchaseNote(isPresented: $showsPurchaseNote)
        .sheet(item: $page) { page in
            NavigationStack {
                InfoPageView(page: page)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button { self.page = nil } label: { Image(systemName: "xmark") }.accessibilityLabel("Close")
                        }
                    }
            }
            .tint(Color(.ink))
        }
    }

    private func link(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(Color(.inkSecondary))
                .padding(.horizontal, 9)
                .frame(minHeight: typeSize.isAccessibilitySize ? 44 : 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A short race against three others, from third to first.
nonisolated struct ProRace {
    static let lap = 15.0
    /// The part of the lap where the helmet begins.
    private static let start = 0.62
    /// How far the others are ahead of it at first.
    static let others = [0.115, 0.06, -0.07]

    /// How many laps everyone has driven.
    let mine: Double
    let theirs: [Double]

    init(at time: Double) {
        let base = Self.start + time / Self.lap
        // Between second 2 and second 8 it is faster than the others.
        mine = base + 0.2 * Curve.soft((time - 2) / 6)
        theirs = Self.others.map { base + $0 }
    }

    var place: Int { 1 + theirs.count { $0 > mine } }

    /// The position of another car.
    func place(of index: Int) -> Int { 1 + (theirs + [mine]).count { $0 > theirs[index] } }

    var words: String { place == 1 ? "You're leading" : place == 2 ? "You're 2nd" : "You're 3rd" }
}

/// A track on the design's screen.
nonisolated struct StageTrack: Equatable {
    let path: [CGPoint]
    /// Where its picture is.
    let frame: CGRect

    /// The flat picture, between the buttons at the top and the panel of Pro.
    init(flat path: [CGPoint]) {
        self.path = path
        let size = CGSize(width: 402, height: 301.5)
        let left = path.map(\.x).min() ?? 0, right = path.map(\.x).max() ?? 1
        let top = path.map(\.y).min() ?? 0, bottom = path.map(\.y).max() ?? 1
        let scale = min(1, 325 / max(1, (right - left) * size.width), 168 / max(1, (bottom - top) * size.height))
        frame = CGRect(
            x: 201 - (left + right) / 2 * size.width * scale, y: 223 - (top + bottom) / 2 * size.height * scale,
            width: size.width * scale, height: size.height * scale
        )
    }

    init(path: [CGPoint], frame: CGRect) {
        self.path = path
        self.frame = frame
    }

    func place(at part: Double) -> CGPoint {
        let point = path.point(at: part)
        return CGPoint(x: frame.minX + point.x * frame.width, y: frame.minY + point.y * frame.height)
    }

    /// Which way the track goes there, in degrees. Over a short piece of it, so corners are turned smoothly.
    func heading(at part: Double) -> Double {
        let back = place(at: part - 0.012), front = place(at: part + 0.02)
        return atan2(front.y - back.y, front.x - back.x) * 180 / .pi
    }
}

extension AppModel {
    /// The first race of their order, live or next. Any other one when that has no track picture.
    var proRace: RaceWeekend? {
        let hasPath = { (race: RaceWeekend) in !self.library.path(forImage: race.circuitImage).isEmpty }
        return firstRace.flatMap { hasPath($0) ? $0 : nil } ?? weekends.first(where: hasPath) ?? library.weekends.first(where: hasPath)
    }
}

struct ProScene: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let race = app.proRace, let picture = race.circuitImage {
            let track = StageTrack(flat: app.library.path(forImage: picture))
            ZStack(alignment: .topLeading) {
                SeriesPicture(name: picture, series: race.series) { $0.resizable().scaledToFit() }
                    .frame(width: track.frame.width, height: track.frame.height)
                    .offset(x: track.frame.minX, y: track.frame.minY)
                TimelineView(.animation(paused: reduceMotion)) { context in
                    let now = ProRace(at: reduceMotion ? 20 : flow.time(at: context.date))
                    ForEach(now.theirs.indices, id: \.self) { index in
                        PositionBall(position: now.place(of: index), size: 26)
                            .dynamicTypeSize(.large)
                            .position(track.place(at: now.theirs[index]))
                    }
                }
            }
            .accessibilityHidden(true)
        }
    }
}

/// The lap and their place. In front of the helmet, like all words.
struct ProLabel: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Only as often as the words can change.
        TimelineView(.periodic(from: .now, by: 0.1)) { context in
            let words = ProRace(at: reduceMotion ? 20 : flow.time(at: context.date)).words
            HStack(spacing: 9) {
                if let race = app.proRace, app.isLive(race), let live = app.live.snapshot(race.id) {
                    Text(live.progress).foregroundStyle(Color(.inkSecondary))
                }
                Text(words).fontWeight(.semibold).foregroundStyle(Color(.ink)).contentTransition(.opacity)
            }
            .animation(.easeOut(duration: 0.2), value: words)
            .font(.subheadline)
            .monospacedDigit()
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            .padding(.horizontal, 16)
            .frame(height: 35)
            .background(.regularMaterial, in: .capsule)
            .overlay { Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 1) }
            .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
        }
        .frame(width: OnboardingLayout.design.width)
        .offset(y: 315)
        .accessibilityHidden(true)
    }
}
