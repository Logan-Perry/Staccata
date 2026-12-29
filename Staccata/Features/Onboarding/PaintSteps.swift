//
//  PaintSteps.swift
//  Staccata
//

import SwiftUI

/// The seven colors, for the helmet or for its stripe.
struct ColorChoice: View {
    enum Part { case body, stripe }

    let part: Part
    let motion: HelmetMotion
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var chosen: HelmetColor? { part == .body ? app.settings.draft.body : app.settings.draft.stripe }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(HelmetColor.allCases) { color in
                Button { app.paint(part, color, motion: motion, isStill: reduceMotion) } label: {
                    ColorDot(color: color.color, size: 38, isChosen: color == chosen)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(color.rawValue.capitalized), \(part == .body ? "helmet" : "stripe") color")
                .accessibilityAddTraits(color == chosen ? .isSelected : [])
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .sensoryFeedback(.selection, trigger: chosen)
    }
}

extension AppModel {
    func paint(_ part: ColorChoice.Part, _ color: HelmetColor, motion: HelmetMotion, isStill: Bool) {
        let old = settings.draft.tones
        if part == .body { settings.draft.body = color } else { settings.draft.stripe = color }
        if settings.draft.tones != old { motion.paint(over: old, isStill: isStill) }
    }

    /// Another color than now, and never a stripe that cannot be seen.
    func surprise(_ part: ColorChoice.Part, motion: HelmetMotion, isStill: Bool) {
        let draft = settings.draft, taken = part == .body ? [draft.body] : [draft.body, draft.stripe]
        guard let color = HelmetColor.allCases.filter({ !taken.contains($0) }).randomElement() else { return }
        paint(part, color, motion: motion, isStill: isStill)
    }
}

/// The part of the scene that turns the helmet with the finger.
struct HelmetHandle: View {
    let motion: HelmetMotion
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 3)
                    .onChanged { motion.drag(by: $0.translation.width) }
                    .onEnded { motion.letGo(speed: $0.velocity.width, isStill: reduceMotion) }
            )
            .accessibilityElement()
            .accessibilityLabel(app.settings.draft.body == nil ? "Your helmet, not painted yet" : app.settings.draft.helmet.spoken)
    }
}

/// The words of the reveal. They come with the light.
struct RevealWords: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = flow.time(at: context.date)
            OnboardingTitle(step: .reveal, title: "Looks fast.", detail: words, top: 21, alignment: .center, shown: reduceMotion ? [1, 1] : [
                Curve.out((time - Reveal.title) / 0.5), Curve.out((time - Reveal.words) / 0.5)
            ])
        }
    }

    private var words: String {
        let paint = app.settings.draft.helmet, body = paint.body.rawValue.capitalized
        return paint.body == paint.stripe ? "\(body) all over, painted by you." : "\(body) with a \(paint.stripe.rawValue) stripe, painted by you."
    }
}

/// The dark around the helmet, a little lighter behind it.
struct RevealDark: View {
    let center: UnitPoint

    var body: some View {
        // One shape. Two on top of each other would be seen while they fade.
        RadialGradient(
            colors: [Color(red: 32 / 255, green: 33 / 255, blue: 40 / 255), Color(red: 10 / 255, green: 10 / 255, blue: 12 / 255)],
            center: center, startRadius: 40, endRadius: 270
        )
        .accessibilityHidden(true)
    }
}
