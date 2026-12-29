//
//  Opening.swift
//  Staccata
//

import SwiftUI
import UIKit

/// The loading animation over Today: a brake pad that grows into the first card. The very first one also leaves our
/// name behind on its way, and grows into the panel of Welcome.
///
/// Knows the one time everything is drawn from, and where the parts of the card are. `OpeningView` draws it.
@Observable
final class Opening {
    enum Part: Hashable { case card, chip, title, track, row(Int), panel, heading, line, button, note }
    enum Ending { case morph, fade }

    /// Before the onboarding, and not before Today.
    let isFirst: Bool
    /// Whether it is still over the page. Everything heavy waits until it is not.
    private(set) var isPlaying: Bool
    /// `nil` while there is only the plain color of the launch screen.
    private(set) var start: Date?
    /// When the pad starts to grow, in seconds. Later than usual when the data takes long.
    private(set) var ready = Double.infinity
    private(set) var ending = Ending.morph
    /// The first card, once it is on screen.
    private(set) var target: MorphTarget?
    /// The track of the card on screen, along the way the cars drive.
    private(set) var trackPath = Path()

    @ObservationIgnored private(set) var parts: [Part: CGRect] = [:]
    /// Whether the card says LIVE.
    @ObservationIgnored var isLive = false
    @ObservationIgnored var track: [CGPoint] = []
    /// Where the bars at the bottom of Today begin.
    @ObservationIgnored var bottom = CGFloat.infinity

    /// Today is built behind the plain color for up to this long, so it cannot make the pad stutter.
    /// Longer before the onboarding, which is built together with Today.
    private var patience: Double { isFirst ? 1 : 0.4 }
    /// How long after the data a page without a card is taken as built.
    private static let grace = 0.2

    private var earliest: Double { isFirst ? FirstOpening.earliest : EverydayOpening.earliest }

    init(plays: Bool, isFirst: Bool = false) {
        isPlaying = plays
        self.isFirst = isFirst
    }

    func time(at date: Date) -> Double {
        #if DEBUG
        if let frozen = Self.frozenTime, start != nil { return ready.isFinite ? frozen : min(frozen, earliest) }
        #endif
        return start.map { date.timeIntervalSince($0) } ?? 0
    }

    func report(_ part: Part, _ frame: CGRect) {
        guard isPlaying, frame.width > 0 else { return }
        parts[part] = frame
    }

    /// Whether what the pad grows into can be seen now.
    func showsTarget(at time: Double) -> Bool {
        isFirst ? FirstOpening.showsPanel(at: time, ready: ready) : EverydayOpening.showsCard(at: time, ready: ready)
    }

    /// When Welcome begins to move.
    var welcomeStart: Date? {
        guard isFirst, ready.isFinite else { return nil }
        return start?.addingTimeInterval(ready + (ending == .morph ? FirstOpening.track : 0))
    }

    /// Goes at once. For a link that opens another page.
    func skip() { isPlaying = false }

    /// Plays from the plain color to the end.
    func play(in library: RaceLibrary, reduceMotion: Bool) async {
        guard isPlaying else { return }
        let launched = Date.now
        var loaded: Date?
        /// Whether the page under the pad is there, or can no longer come.
        func isBuilt() -> Bool {
            if library.phase == .failed { return true }
            guard library.phase == .loaded else { return false }
            if parts[isFirst ? .panel : .card] != nil { return true }
            loaded = loaded ?? .now
            return loaded.map { Date.now.timeIntervalSince($0) > Self.grace } ?? false
        }
        while !isBuilt(), Date.now.timeIntervalSince(launched) < patience { await Self.nextFrame() }
        // The layout is known a moment before it has been drawn.
        for _ in 0..<3 { await Self.nextFrame() }
        start = .now
        let voice = Task {
            if isFirst { return AccessibilityNotification.Announcement("Staccata").post() }
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled { AccessibilityNotification.Announcement("Staccata is loading").post() }
        }
        while !isBuilt(), isPlaying { await Self.nextFrame() }
        voice.cancel()
        // A page that came late still has to be drawn, while the pad only waits.
        if let start, Date.now.timeIntervalSince(start) > earliest { for _ in 0..<3 { await Self.nextFrame() } }

        measure()
        ending = target == nil || reduceMotion ? .fade : .morph
        let least = isFirst && ending == .fade ? FirstOpening.still : earliest
        ready = max(least, start.map { Date.now.timeIntervalSince($0) } ?? 0)
        let length = ending == .fade ? EverydayOpening.fade : isFirst ? FirstOpening.morph : EverydayOpening.morph
        #if DEBUG
        if Self.frozenTime != nil { return await Self.forever() }
        #endif
        if let start { try? await Task.sleep(for: .seconds(max(0, start.addingTimeInterval(ready + length + 0.03).timeIntervalSinceNow))) }
        isPlaying = false
    }

    /// The card can only be reached when it and its rows are on screen, and not behind the bars.
    private func measure() {
        if isFirst {
            guard let panel = parts[.panel], let title = parts[.heading], let line = parts[.line], let button = parts[.button] else { return }
            target = MorphTarget(panel: panel, radius: 38, title: title, line: line, button: button)
            return
        }
        guard let card = parts[.card], card.minX >= 0 else { return }
        let rows = (0..<3).compactMap { parts[.row($0)] }
        guard !rows.isEmpty, rows.allSatisfy({ $0.midY < bottom }) else { return }
        target = MorphTarget(card: card, radius: RaceCard.radius, rows: rows)
        if let frame = parts[.track], track.count > 1 {
            trackPath = Path { path in
                path.addLines(track.map { CGPoint(x: frame.minX + $0.x * frame.width, y: frame.minY + $0.y * frame.height) })
                path.closeSubpath()
            }
        }
    }

    private static func nextFrame() async { try? await Task.sleep(for: .seconds(1.0 / 60)) }

    #if DEBUG
    /// Stops the opening at one moment, to compare it with the design: `-openingTime 1.23`.
    private static let frozenTime = UserDefaults.standard.object(forKey: "openingTime").map { _ in UserDefaults.standard.double(forKey: "openingTime") }
    /// Makes the data come late: `-openingDelay 4`.
    static let delay = UserDefaults.standard.double(forKey: "openingDelay")

    private static func forever() async {
        while !Task.isCancelled { try? await Task.sleep(for: .seconds(60)) }
    }
    #endif
}

/// How the app was started. A widget, a notification or a Live Activity opens a page, and that shows at once.
final class LaunchDelegate: NSObject, UIApplicationDelegate {
    private(set) static var opensPage = false

    func application(
        _ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        Self.opensPage = !options.urlContexts.isEmpty || options.notificationResponse != nil || !options.userActivities.isEmpty
        return UISceneConfiguration(name: nil, sessionRole: session.role)
    }
}

// MARK: - The parts of the card

extension EnvironmentValues {
    /// Only set for the card that the pad grows into.
    @Entry var openingCard: Opening?
}

extension View {
    /// Tells the opening where this part of the card is.
    func openingPart(_ part: Opening.Part) -> some View { modifier(OpeningPart(part: part)) }

    /// Changes with the opening, from the same time as the pad.
    func openingReveal(_ change: OpeningReveal.Change) -> some View { modifier(OpeningReveal(change: change)) }
}

private struct OpeningPart: ViewModifier {
    let part: Opening.Part
    @Environment(\.openingCard) private var opening

    func body(content: Content) -> some View {
        let isMeasured = opening?.isPlaying == true
        content.onGeometryChange(for: CGRect.self) { isMeasured ? $0.frame(in: .global) : .zero } action: { opening?.report(part, $0) }
    }
}

struct OpeningReveal: ViewModifier {
    enum Change {
        /// The whole card, or the panel of Welcome, stays away until the pad has its place.
        case card
        /// Comes up by 10 points. The pad uncovers it.
        case title
    }

    let change: Change
    @Environment(\.openingCard) private var opening

    func body(content: Content) -> some View {
        let isPlaying = opening?.isPlaying == true
        TimelineView(.animation(paused: !isPlaying)) { context in
            if let opening, isPlaying, opening.ending == .morph || opening.isFirst && !opening.ready.isFinite {
                let time = opening.time(at: context.date)
                content
                    .opacity(change == .card && !opening.showsTarget(at: time) ? 0 : 1)
                    .offset(y: change == .title ? 10 * (1 - EverydayOpening.title(at: time, ready: opening.ready)) : 0)
            } else {
                content.opacity(1).offset(y: 0)
            }
        }
    }
}
