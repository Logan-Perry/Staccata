//
//  HeroTrack.swift
//  Staccata
//

import SwiftUI

/// The upright picture of a circuit, and the path on it that the cars drive.
struct HeroImage {
    let name: String
    let path: [CGPoint]

    /// Every upright picture has this size.
    static let size = CGSize(width: 402, height: 420)

    /// `nil` when there is no track picture.
    init?(circuit: String?, library: RaceLibrary) {
        guard let circuit else { return nil }
        name = circuit.replacingOccurrences(of: "circuit-", with: "hero-")
        path = library.heroPath(forImage: circuit)
    }
}

/// How large a picture has to be for its drawn track to fit in a space, and where the track is in it.
struct HeroPicture: Equatable {
    /// From the middle of the track to its outside.
    private static let edge: CGFloat = 12

    let picture: CGSize
    /// The drawn track, without the empty space around it.
    let box: CGRect

    init(track: HeroImage?, height: CGFloat, maxWidth: CGFloat) {
        let path = track?.path ?? []
        let size = HeroImage.size
        guard let left = path.map(\.x).min(), let right = path.map(\.x).max(),
              let top = path.map(\.y).min(), let bottom = path.map(\.y).max(), right > left, bottom > top
        else {
            // Races without a track show a tile.
            picture = CGSize(width: min(220, maxWidth), height: min(150, height))
            box = CGRect(origin: .zero, size: picture)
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
    }
}

/// The big upright track, with its cars while the race is live. As large as the drawn track, with the shadow
/// running over the edges.
struct HeroTrack: View {
    let circuit: String?
    let series: Series
    let height: CGFloat
    let maxWidth: CGFloat
    /// The race whose cars drive on it.
    var weekend: RaceWeekend?
    var big: CGFloat = 26
    var small: CGFloat = 10
    var selected: String?
    /// Numbered corners, as fractions of the upright picture.
    var marks: [CornerMark] = []
    /// Set when a page can grow out of this picture.
    var trackKey: String?
    @Environment(AppModel.self) private var app
    @Environment(\.pageTrackKey) private var pageTrackKey

    var body: some View {
        let track = HeroImage(circuit: circuit, library: app.library)
        let layout = HeroPicture(track: track, height: height, maxWidth: maxWidth)
        Color.clear
            .frame(width: layout.box.width, height: layout.box.height)
            .overlay(alignment: .topLeading) {
                picture(track)
                    .frame(width: layout.picture.width, height: layout.picture.height)
                    .overlay(alignment: .topLeading) { balls(in: layout.picture) }
                    .openingPart(.track)
                    .offset(x: -layout.box.minX, y: -layout.box.minY)
            }
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func picture(_ track: HeroImage?) -> some View {
        if let track {
            let aspect = HeroImage.size.width / HeroImage.size.height
            if let weekend, app.settings.hasStarted, app.isLive(weekend), let live = app.live.snapshot(weekend.id) {
                CircuitWithCars(
                    imageName: track.name,
                    path: track.path,
                    cars: live.cars,
                    lapSeconds: live.race.lapSeconds,
                    leaderFraction: live.race.leaderFraction,
                    start: app.live.carStart,
                    selected: selected,
                    big: big,
                    small: small,
                    label: "",
                    trackKey: trackKey,
                    aspect: aspect
                )
            } else {
                TrackPicture(name: track.name, key: trackKey ?? pageTrackKey, aspect: aspect)
            }
        } else {
            FallbackCircuit(series: series, radius: 32)
        }
    }

    private func balls(in size: CGSize) -> some View {
        ZStack {
            ForEach(marks, id: \.number) { mark in
                PositionBall(position: mark.number)
                    // Part of the picture, so the balls do not grow with the text.
                    .dynamicTypeSize(.large)
                    .position(x: mark.x * size.width, y: mark.y * size.height)
            }
        }
        .frame(width: size.width, height: size.height)
    }
}

/// The tracks of a day next to each other. One alone sits in the middle.
struct TrackRow: View {
    let races: [RaceWeekend]
    var height: CGFloat = 110
    /// Where on the page this is, so a race page can grow out of its track.
    let place: String

    var body: some View {
        HStack(spacing: 6) {
            ForEach(races) { weekend in
                CircuitPicture(
                    name: weekend.circuitImage, series: weekend.series,
                    width: races.count == 1 ? 170 : nil, trackKey: weekend.trackKey(in: place)
                )
                .frame(maxWidth: races.count == 1 ? 170 : .infinity)
            }
        }
        .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Every upright track") { UprightTracks().loadedPreview() }

private struct UprightTracks: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 14) {
                ForEach(app.library.weekends) { weekend in
                    VStack(spacing: 2) {
                        HeroTrack(circuit: weekend.circuitImage, series: weekend.series, height: 90, maxWidth: 72)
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
