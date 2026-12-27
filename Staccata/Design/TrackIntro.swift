//
//  TrackIntro.swift
//  Staccata
//

import SwiftUI
import UIKit

/// The track at the top of a race page. The first time a race is opened, a light runs one lap around it,
/// and then the lap length and corners fade in underneath.
struct TrackIntro<Track: View>: View {
    let weekend: RaceWeekend
    /// The track waits in the dark and is lit by the lap. Off when cars are already driving on it.
    let dimsTrack: Bool
    /// How far the next part of the page moves up when there are no facts to show.
    let bottomTuck: CGFloat
    /// Extra space between the track and the line under it.
    var bottomMargin: CGFloat = 0
    @ViewBuilder let track: Track

    private enum Phase: Equatable {
        case waiting, running, done
    }

    @State private var phase: Phase?
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static var lapTime: TimeInterval { 1.1 }
    /// Long enough for the page to have settled.
    private static var delay: Duration { .seconds(0.6) }

    private var path: [CGPoint] { app.library.path(forImage: weekend.circuitImage) }

    private var current: Phase {
        phase ?? (reduceMotion || path.count < 2 || app.drawnTracks.contains(weekend.id) ? .done : .waiting)
    }

    /// Lap length and corners. The full set is further down the page.
    private var facts: [RaceFact] {
        (app.library.detail(for: weekend.id)?.facts ?? []).filter { ["Lap length", "Corners"].contains($0.label) }
    }

    private var showsFacts: Bool { weekend.circuitImage != nil && !facts.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            track
                .opacity(dimsTrack && current != .done ? 0.28 : 1)
                .overlay {
                    // In place while waiting too, so everything is loaded when the light sets off.
                    if current != .done {
                        LapLight(
                            imageName: dimsTrack ? weekend.circuitImage : nil,
                            path: path,
                            duration: Self.lapTime,
                            isRunning: current == .running
                        ) {
                            withAnimation(.easeOut(duration: 0.45)) { phase = .done }
                        }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .padding(.horizontal, -Theme.circuitBleed)
                        // Stays until the track underneath is fully lit, so nothing dims in between.
                        .transition(.asymmetric(
                            insertion: .identity,
                            removal: .opacity.animation(.linear(duration: 0.15).delay(0.45))
                        ))
                    }
                }
            // The empty space in the picture is taken off the track. A line of text is too low to give that much.
            .padding(.bottom, showsFacts ? bottomMargin - app.library.heroTrim(forImage: weekend.circuitImage).bottom : 0)
            if showsFacts {
                factLine
                    .opacity(current == .done ? 1 : 0)
                    .offset(y: current == .done ? 0 : 6)
                    .padding(.bottom, 14)
            } else {
                Color.clear.frame(height: 0).padding(.bottom, -bottomTuck)
            }
        }
        .task { await play() }
    }

    private var factLine: some View {
        HStack(spacing: 18) {
            ForEach(facts, id: \.self) { fact in
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(fact.value)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color(.ink))
                    Text(fact.label == "Corners" ? "corners" : "lap")
                        .font(.subheadline)
                        .foregroundStyle(Color(.inkSecondary))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(fact.label), \(fact.value)")
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, Theme.textMargin)
    }

    private func play() async {
        guard current == .waiting else { return }
        let path = path
        Task { await LapHaptics.shared.prepare(path: path, duration: Self.lapTime, pace: .lap) }
        try? await Task.sleep(for: Self.delay)
        // Left before it began, so it can still play next time.
        guard !Task.isCancelled else { return }
        phase = .running
        app.drawnTracks.insert(weekend.id)
    }
}

/// A light with a fading tail that runs once around the track and lights it up. The glow around the track
/// is left out, because it looks cut off when only a part of it shows.
///
/// Made of Core Animation layers, because those keep moving while the app is busy loading the page.
private struct LapLight: UIViewRepresentable {
    /// Set to light up a dimmed picture along the way.
    let imageName: String?
    let path: [CGPoint]
    let duration: TimeInterval
    let isRunning: Bool
    let onFinish: () -> Void

    func makeUIView(context: Context) -> LapLightView {
        LapLightView(imageName: imageName, path: path, duration: duration)
    }

    func updateUIView(_ view: LapLightView, context: Context) {
        view.onFinish = onFinish
        if isRunning { view.run() }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: LapLightView, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions()
    }
}

private final class LapLightView: UIView {
    var onFinish: () -> Void = {}

    private let path: [CGPoint]
    private let duration: TimeInterval
    private let picture = CALayer()
    /// The part of the track that is lit.
    private let lit = CAShapeLayer()
    private var track: LitTrack?
    /// Strokes of different lengths on top of each other, so the tail gets brighter toward the light.
    private let tail: [CAShapeLayer]
    private let head = CAGradientLayer()
    private var hasRun = false
    private var isFinished = false

    /// How much of the lap the tail covers.
    private static let tailLength = 0.16
    private static let tailLayers = 7

    init(imageName: String?, path: [CGPoint], duration: TimeInterval) {
        self.path = path
        self.duration = duration
        tail = (0..<Self.tailLayers).map { _ in CAShapeLayer() }
        super.init(frame: .zero)
        isUserInteractionEnabled = false

        lit.strokeColor = UIColor.white.cgColor
        lit.fillColor = nil
        lit.lineCap = .round
        lit.lineJoin = .round
        lit.strokeEnd = 0
        picture.contentsGravity = .resizeAspect
        picture.mask = lit
        layer.addSublayer(picture)

        for (index, stroke) in tail.enumerated() {
            stroke.lineWidth = 2 + 4 * CGFloat(index + 1) / CGFloat(Self.tailLayers)
            stroke.strokeColor = UIColor.white.withAlphaComponent(0.24).cgColor
            stroke.fillColor = nil
            stroke.lineJoin = .round
            stroke.strokeEnd = 0
            layer.addSublayer(stroke)
        }

        head.type = .radial
        head.colors = [1, 0.85, 0.25, 0].map { UIColor.white.withAlphaComponent($0).cgColor }
        head.locations = [0, 0.22, 0.5, 1]
        head.startPoint = CGPoint(x: 0.5, y: 0.5)
        head.endPoint = CGPoint(x: 1, y: 1)
        head.bounds = CGRect(x: 0, y: 0, width: 40, height: 40)
        head.opacity = 0
        layer.addSublayer(head)

        if let imageName {
            Task { [weak self] in
                guard let track = await LitTrack.load(imageName, path: path), let self else { return }
                self.track = track
                picture.contents = track.image
                setNeedsLayout()
            }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let line = lapPath.cgPath
        picture.frame = bounds
        for shape in tail { shape.path = line }
        if let track {
            let middle = lapPath
            middle.apply(CGAffineTransform(translationX: 0, y: track.offset * bounds.width))
            lit.frame = bounds
            lit.path = middle.cgPath
            lit.lineWidth = track.width * bounds.width
        }
        CATransaction.commit()
    }

    private var lapPath: UIBezierPath {
        let line = UIBezierPath()
        for (index, point) in path.enumerated() {
            let place = CGPoint(x: point.x * bounds.width, y: point.y * bounds.height)
            index == 0 ? line.move(to: place) : line.addLine(to: place)
        }
        line.close()
        return line
    }

    func run() {
        guard !hasRun else { return }
        hasRun = true
        layoutIfNeeded()

        CATransaction.begin()
        CATransaction.setAnimationDuration(duration)
        CATransaction.setAnimationTimingFunction(LapPace.lap.timingFunction)
        CATransaction.setCompletionBlock { [weak self] in self?.finish() }

        for shape in [lit] + tail { animate(shape, "strokeEnd", from: 0, to: 1) }
        for (index, stroke) in tail.enumerated() {
            let length = Self.tailLength * (1 - Double(index) / Double(Self.tailLayers))
            animate(stroke, "strokeStart", from: -length, to: 1 - length)
        }

        let ride = CAKeyframeAnimation(keyPath: "position")
        ride.path = lapPath.cgPath
        ride.calculationMode = .paced
        ride.fillMode = .forwards
        ride.isRemovedOnCompletion = false
        head.add(ride, forKey: "lap")
        CATransaction.commit()

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        head.opacity = 1
        CATransaction.commit()
        Task { await LapHaptics.shared.start() }
    }

    /// The light goes out, and the track stays lit.
    private func finish() {
        isFinished = true
        CATransaction.begin()
        CATransaction.setAnimationDuration(0.3)
        for light in tail + [head] { light.opacity = 0 }
        CATransaction.commit()
        onFinish()
    }

    /// The page was closed or covered during the lap.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil, hasRun, !isFinished { Task { await LapHaptics.shared.stop() } }
    }

    private func animate(_ layer: CAShapeLayer, _ key: String, from: Double, to: Double) {
        let animation = CABasicAnimation(keyPath: key)
        animation.fromValue = from
        animation.toValue = to
        animation.fillMode = .forwards
        animation.isRemovedOnCompletion = false
        layer.add(animation, forKey: key)
    }
}
