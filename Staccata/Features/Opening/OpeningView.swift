//
//  OpeningView.swift
//  Staccata
//

import SwiftUI

/// Draws the opening on top of the whole app. The page is under it the whole time, and shows through the holes that
/// are cut into the pad. So the last moment is the page itself.
struct OpeningView: View {
    let opening: Opening
    let progress: Double
    @Environment(\.self) private var environment
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The red of the brake pad on the app icon, #FF0033.
    private static let red = Color(red: 1, green: 0, blue: 51 / 255)

    var body: some View {
        let colors = Colors(environment, red: Self.red)
        TimelineView(.animation) { context in
            let time = opening.time(at: context.date)
            Canvas { canvas, size in
                let frame = frame(at: time, size: size)
                guard !frame.isOver else { return }
                canvas.fill(Path(CGRect(origin: .zero, size: size)), with: .color(colors.background.opacity(frame.background)))
                if opening.start != nil { drawPad(frame, at: time, colors: colors, size: size, in: canvas) }
            }
            .overlay { if time > 2, !opening.ready.isFinite { slowLine } }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func frame(at time: Double, size: CGSize) -> OpeningFrame {
        let middle = CGPoint(x: size.width / 2, y: size.height / 2)
        if opening.ending == .morph, let target = opening.target {
            return EverydayOpening.frame(at: time, ready: opening.ready, middle: middle, target: target)
        }
        return EverydayOpening.fadeFrame(at: time, ready: opening.ready, middle: middle, isStill: reduceMotion)
    }

    /// Under the pad when the data takes long.
    private var slowLine: some View {
        Capsule()
            .fill(Color(.surfaceFill))
            .overlay(alignment: .leading) { Capsule().fill(Color(.ink)).frame(width: 80 * progress) }
            .frame(width: 80, height: 3)
            .offset(y: 70)
            .animation(.easeOut(duration: 0.3), value: progress)
            .transition(.opacity)
    }

    // MARK: Drawing

    private func drawPad(_ frame: OpeningFrame, at time: Double, colors: Colors, size: CGSize, in canvas: GraphicsContext) {
        var canvas = canvas
        canvas.opacity = frame.opacity
        let turn = CGAffineTransform(translationX: frame.pad.midX, y: frame.pad.midY)
            .rotated(by: frame.degrees * .pi / 180)
            .translatedBy(x: -frame.pad.midX, y: -frame.pad.midY)

        // On a small screen the card reaches under the bars. There the pad goes away with the background.
        let pad = Path(roundedRect: frame.pad, cornerRadius: frame.radius, style: .continuous).applying(turn)
        let shadow = GraphicsContext.Shading.style(
            colors.pad(frame.fade).shadow(.drop(color: .black.opacity(0.14 * frame.fade * frame.background), radius: 18, y: 12))
        )
        let isMorphing = opening.ending == .morph && opening.target != nil
        canvas.drawLayer { layer in
            layer.fill(pad, with: shadow)
            layer.blendMode = .destinationOut
            if isMorphing { cut(frame, at: time, size: size, in: layer) }
        }
        for bar in frame.bars where bar.rect.width > 0.5 && bar.rect.height > 0.5 {
            let shape = Path(roundedRect: bar.rect, cornerRadius: min(bar.rect.width, bar.rect.height) / 2).applying(turn)
            canvas.fill(shape, with: .color(colors.bar(bar.ink)))
        }
    }

    /// The holes through which the real card shows.
    private func cut(_ frame: OpeningFrame, at time: Double, size: CGSize, in layer: GraphicsContext) {
        let ready = opening.ready, parts = opening.parts
        if opening.bottom < size.height, frame.background < 1 {
            let below = CGRect(x: 0, y: opening.bottom, width: size.width, height: size.height - opening.bottom)
            layer.fill(Path(below), with: .color(.black.opacity(1 - frame.background)))
        }
        let title = EverydayOpening.title(at: time, ready: ready)
        if title > 0, let rect = parts[.title] {
            // It comes up from below, and LIVE is right above it.
            let hole = CGRect(x: rect.minX - 4, y: rect.minY - 2, width: rect.width + 8, height: rect.height + 14)
            layer.fill(Path(hole), with: .color(.black.opacity(title)))
        }
        if let chip = parts[.chip] {
            if opening.isLive {
                let open = EverydayOpening.liveChip(at: time, ready: ready)
                if open > 0 { layer.fill(Path(CGRect(x: chip.minX, y: chip.minY, width: chip.width * open, height: chip.height)), with: .color(.black)) }
            } else if title > 0 {
                layer.fill(Path(chip), with: .color(.black.opacity(title)))
            }
        }
        cutTrack(EverydayOpening.track(at: time, ready: ready), in: layer)
        for (index, bar) in frame.bars.enumerated() where bar.wipe > 0 {
            guard let row = parts[.row(index)] else { continue }
            // Without what is under the shadow of a position at the left, and to the end when the bar is gone.
            let end = bar.wipe < 1 ? bar.rect.minX : row.maxX + 8
            layer.fill(Path(CGRect(x: row.minX - 8, y: row.minY - 1, width: end - row.minX + 8, height: row.height + 2)), with: .color(.black))
        }
    }

    /// Along the way the cars drive. Its shadow is wider than the line, so the rest of the picture fades in at the end.
    private func cutTrack(_ drawn: Double, in layer: GraphicsContext) {
        guard drawn > 0, let picture = opening.parts[.track] else { return }
        if !opening.trackPath.isEmpty {
            let line = opening.trackPath.trimmedPath(from: 0, to: drawn)
            layer.stroke(line, with: .color(.black), style: StrokeStyle(lineWidth: picture.width * 0.1, lineCap: .butt, lineJoin: .round))
        }
        let rest = opening.trackPath.isEmpty ? drawn : Curve.clamp((drawn - 0.7) / 0.3)
        if rest > 0 { layer.fill(Path(picture.insetBy(dx: -20, dy: -20)), with: .color(.black.opacity(rest))) }
    }

    /// Resolved once, because mixing needs the numbers.
    private struct Colors {
        let background: Color
        private let red: Color.Resolved
        private let card: Color.Resolved
        private let plain: Color.Resolved
        private let ink: Color.Resolved

        init(_ environment: EnvironmentValues, red: Color) {
            background = Color(.launchBackground)
            self.red = red.resolve(in: environment)
            card = Color(.card).resolve(in: environment)
            plain = Color(.launchBackground).resolve(in: environment)
            ink = Color(.ink).resolve(in: environment)
        }

        func pad(_ share: Double) -> Color { mix(red, card, share) }
        func bar(_ share: Double) -> Color { mix(plain, ink, share) }

        private func mix(_ a: Color.Resolved, _ b: Color.Resolved, _ share: Double) -> Color {
            func part(_ a: Float, _ b: Float) -> Double { Curve.mix(Double(a), Double(b), share) }
            return Color(.sRGB, red: part(a.red, b.red), green: part(a.green, b.green), blue: part(a.blue, b.blue))
        }
    }
}
