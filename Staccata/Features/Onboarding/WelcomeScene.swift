//
//  WelcomeScene.swift
//  Staccata
//

import SwiftUI

/// A few tracks that draw themselves, one after the other.
struct WelcomeScene: View {
    let flow: Onboarding
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let races = ["f1-2026-austria", "gtwc-2026-spa-24h", "imsa-2026-watkins-glen", "nascar-2026-sonoma"]
    private static let draw = 2.1, look = 1.5, away = 1.1
    static var length: Double { draw + look + away }

    var body: some View {
        // Empty until the races are loaded.
        let races = Self.races.compactMap(app.library.weekend)
        if !races.isEmpty {
            TimelineView(.animation(paused: reduceMotion)) { context in
                let time = reduceMotion ? Self.draw : flow.time(at: context.date)
                let race = races[Int(time / Self.length) % races.count], own = time.truncatingRemainder(dividingBy: Self.length)
                let gone = Curve.soft((own - Self.draw - Self.look) / Self.away)
                ZStack(alignment: .topLeading) {
                    VStack(spacing: 2) {
                        Text(race.spokenName).font(.title3.bold()).foregroundStyle(Color(.ink))
                        Text(race.series.label).font(.subheadline).foregroundStyle(Color(.inkSecondary))
                    }
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .frame(width: OnboardingLayout.design.width)
                    .opacity(min(Curve.clamp(own / 0.35), 1 - Curve.clamp(gone * 1.4)))
                    .offset(y: 116)
                    DrawnTrack(race: race, drawn: Curve.soft(own / Self.draw), gone: gone, ball: reduceMotion ? 0 : 26 * Curve.clamp(own / 0.12) * Curve.clamp((1 - gone) * 8))
                        .id(race.id)
                }
            }
            .accessibilityHidden(true)
        }
    }
}

/// The upright picture of a track, of which only a part is there.
struct DrawnTrack: View {
    let race: RaceWeekend
    /// How far it is drawn, and how far it has gone away again behind that, from 0 to 1.
    let drawn: Double
    var gone = 0.0
    /// The size of the white ball at the front of the line.
    var ball: CGFloat = 0
    @Environment(AppModel.self) private var app

    /// Where the picture is on the design's screen.
    static func frame(of track: HeroImage?) -> CGRect {
        let layout = HeroPicture(track: track, height: 300, maxWidth: 330)
        return CGRect(
            x: 201 - layout.box.midX, y: 366 - layout.box.midY, width: layout.picture.width, height: layout.picture.height
        )
    }

    static func stage(_ race: RaceWeekend, library: RaceLibrary) -> StageTrack? {
        HeroImage(circuit: race.circuitImage, library: library).map { StageTrack(path: $0.path, frame: frame(of: $0)) }
    }

    var body: some View {
        if let track = HeroImage(circuit: race.circuitImage, library: app.library), track.path.count > 1 {
            let frame = Self.frame(of: track), front = track.path.point(at: min(drawn, 0.99999))
            SeriesPicture(name: track.name, series: race.series) { $0.resizable().scaledToFit() }
                .frame(width: frame.width, height: frame.height)
                .mask { if gone > 0 || drawn < 1 { mask(track.path) } else { Rectangle().padding(-40) } }
                .overlay(alignment: .topLeading) {
                    if ball > 1 {
                        Circle()
                            .fill(.white)
                            .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
                            .frame(width: ball, height: ball)
                            .position(x: front.x * frame.width, y: front.y * frame.height)
                    }
                }
                .offset(x: frame.minX, y: frame.minY)
        }
    }

    private func mask(_ path: [CGPoint]) -> some View {
        Canvas { canvas, size in
            let line = Path { $0.addLines(path.trail(from: gone, to: drawn, in: size)) }
            canvas.stroke(line, with: .color(.black), style: StrokeStyle(lineWidth: size.width * 0.088, lineCap: .round, lineJoin: .round))
            // The shadow is wider than the line, so the rest of the picture comes at the very end.
            let rest = min(Curve.clamp((drawn - 0.95) / 0.05), 1 - Curve.clamp(gone / 0.05))
            if rest > 0 { canvas.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black.opacity(rest))) }
        }
    }
}
