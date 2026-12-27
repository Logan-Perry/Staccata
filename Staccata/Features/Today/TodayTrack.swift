//
//  TodayTrack.swift
//  Staccata
//

import Observation
import SwiftUI

/// How far Today has scrolled. Only the track, the small bar and the big rows read `y`, because it
/// changes on every frame.
@Observable
final class TodayScroll {
    private(set) var y: CGFloat = 0
    /// Nothing is under the small bar yet, so its edge effect can stay away.
    private(set) var isAtRest = true

    func update(_ newY: CGFloat) {
        y = newY
        if isAtRest != (newY < 8) { isAtRest = newY < 8 }
    }
}

/// The picture of a race's track on Today. Upright, except for the tracks that look better sideways.
struct TodayTrackImage {
    let name: String
    let path: [CGPoint]
    let size: CGSize
    let isSideways: Bool

    private static let sideways: Set<String> = ["circuit-glen"]

    /// `nil` when the race has no track picture.
    init?(_ weekend: RaceWeekend, library: RaceLibrary, isAlwaysUpright: Bool = false) {
        guard let image = weekend.circuitImage else { return nil }
        isSideways = !isAlwaysUpright && Self.sideways.contains(image)
        name = isSideways ? image : image.replacingOccurrences(of: "circuit-", with: "hero-")
        path = isSideways ? library.path(forImage: image) : library.heroPath(forImage: image)
        size = isSideways ? CGSize(width: 400, height: 300) : CGSize(width: 402, height: 420)
    }
}

/// The size of a picture on Today, and where the drawn track is in it.
struct HeroPicture: Equatable {
    /// From the middle of the track to its outside.
    private static let edge: CGFloat = 12

    let picture: CGSize
    /// The drawn track, without the empty space around it.
    let box: CGRect
    /// The space it gets on the page. A sideways track takes only what it needs.
    let height: CGFloat
    /// Extra space above and below a sideways track, which fills its box more than an upright one.
    let margin: CGFloat

    /// As high as asked, unless that makes the track too wide.
    init(track: TodayTrackImage?, height: CGFloat, maxWidth: CGFloat) {
        let path = track?.path ?? []
        guard let size = track?.size, let left = path.map(\.x).min(), let right = path.map(\.x).max(),
              let top = path.map(\.y).min(), let bottom = path.map(\.y).max(), right > left, bottom > top
        else {
            // Races without a track show a tile.
            picture = CGSize(width: 220, height: 150)
            box = CGRect(origin: .zero, size: picture)
            self.height = height
            margin = 0
            return
        }
        let scale = min(
            (height - 2 * Self.edge) / ((bottom - top) * size.height),
            (maxWidth - 2 * Self.edge) / ((right - left) * size.width)
        )
        picture = CGSize(width: size.width * scale, height: size.height * scale)
        box = CGRect(
            x: left * picture.width, y: top * picture.height,
            width: (right - left) * picture.width, height: (bottom - top) * picture.height
        ).insetBy(dx: -Self.edge, dy: -Self.edge)
        margin = track?.isSideways == true ? 20 : 0
        self.height = track?.isSideways == true ? box.height + 2 * margin : height
    }
}

extension HeroPicture {
    /// The same for a picture that is always drawn in one size.
    init(path: [CGPoint], picture size: CGSize) {
        let xs = path.map { $0.x * size.width }, ys = path.map { $0.y * size.height }
        picture = size
        margin = 0
        if let left = xs.min(), let right = xs.max(), let top = ys.min(), let bottom = ys.max() {
            box = CGRect(x: left, y: top, width: right - left, height: bottom - top).insetBy(dx: -Self.edge, dy: -Self.edge)
        } else {
            box = CGRect(origin: .zero, size: size)
        }
        height = box.height
    }
}

/// The track with its cars. As large as the drawn track, with the shadow running over the edges.
struct HeroTrack: View {
    let weekend: RaceWeekend
    let layout: HeroPicture
    /// The picture that `layout` was made for. `nil` for the one on Today.
    var track: TodayTrackImage?
    var big: CGFloat = 24
    var showsCars = true
    var selected: String?
    @Environment(AppModel.self) private var app

    var body: some View {
        Color.clear
            .frame(width: layout.box.width, height: layout.box.height)
            .overlay(alignment: .topLeading) {
                picture
                    .frame(width: layout.picture.width, height: layout.picture.height)
                    .offset(x: -layout.box.minX, y: -layout.box.minY)
            }
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var picture: some View {
        if let track = track ?? TodayTrackImage(weekend, library: app.library) {
            let aspect = track.size.width / track.size.height
            if showsCars, app.isLive(weekend), let live = app.live.snapshot(weekend.id) {
                CircuitWithCars(
                    imageName: track.name,
                    path: track.path,
                    cars: live.cars,
                    lapSeconds: live.race.lapSeconds,
                    leaderFraction: live.race.leaderFraction,
                    start: app.live.carStart,
                    selected: selected,
                    big: big,
                    small: 10,
                    label: "",
                    aspect: aspect
                )
            } else {
                TrackPicture(name: track.name, aspect: aspect)
            }
        } else {
            FallbackCircuit(series: weekend.series, radius: 32)
        }
    }
}

/// Puts the track where `HeroDock` says. Its own modifier, so the track itself is not rebuilt on every frame.
struct HeroPlacement: ViewModifier {
    let dock: HeroDock
    let scroll: TodayScroll
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let y = scroll.y
        let isParked = y > dock.end - 32
        let place = reduceMotion ? still(isParked: isParked, y: y) : dock.track(at: y)
        content
            .scaleEffect(place.scale)
            // The page's space starts below the safe area, the dock's at the top of the screen.
            .position(x: place.center.x, y: place.center.y - dock.safeTop)
            .opacity(reduceMotion ? opacity(at: y) : 1)
            // A track that scrolls away goes under the bar.
            .zIndex(reduceMotion && !isParked ? 0 : 2)
    }

    /// With Reduce Motion the track either scrolls with the page or sits in the bar.
    private func still(isParked: Bool, y: CGFloat) -> HeroDock.Placement {
        if isParked { return HeroDock.Placement(center: dock.dockCenter, scale: dock.dockScale) }
        let rest = dock.trackTop + dock.trackSize.height / 2
        return HeroDock.Placement(center: CGPoint(x: dock.centerX, y: rest - y), scale: 1)
    }

    /// Fades out between 340 and 400, and in between 400 and 440, on a page that parks at 432.
    private func opacity(at y: CGFloat) -> CGFloat {
        let turn = dock.end - 32
        return min(1, max(0, y < turn ? (turn - y) / 60 : (y - turn) / 40))
    }
}

/// The small glass bar at the top left, with the race that is chosen below.
struct TodayBar: View {
    let weekend: RaceWeekend
    let dock: HeroDock
    let scroll: TodayScroll
    let maxWidth: CGFloat
    @Environment(AppModel.self) private var app

    var body: some View {
        // Not there at all at rest, so VoiceOver cannot find it either.
        if dock.bar(at: scroll.y).opacity > 0 {
            TimelineView(.everyMinute) { _ in
                let race = app.todayRace(weekend)
                DockBar(
                    id: weekend.id, title: race.name, detail: race.barLine, hint: race.hint,
                    dock: dock, scroll: scroll, maxWidth: maxWidth
                ) {
                    app.open(weekend)
                }
            }
        }
    }
}

/// The old race fades out while the new one fades in and slides in from the right.
private struct RaceSwitch: Transition {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .offset(x: phase == .willAppear && !reduceMotion ? 12 : 0)
    }
}

extension AnyTransition {
    static var raceSwitch: AnyTransition { AnyTransition(RaceSwitch()) }
}

#if DEBUG
#Preview("Every track on Today") { UprightTracks().loadedPreview() }

private struct UprightTracks: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 14) {
                ForEach(app.library.weekends) { weekend in
                    let track = TodayTrackImage(weekend, library: app.library)
                    VStack(spacing: 2) {
                        HeroTrack(weekend: weekend, layout: HeroPicture(track: track, height: 90, maxWidth: 72))
                            .frame(height: 90)
                        Text(weekend.spokenName).font(.caption2).lineLimit(1).minimumScaleFactor(0.5)
                    }
                }
            }
            .padding(8)
        }
        .background(Color(.appBackground))
    }
}
#endif
