//
//  MarkedTrack.swift
//  Staccata
//

import SwiftUI

/// A track picture with numbered corners. The balls belong to the picture and scale with it.
struct MarkedTrack: View {
    let image: String
    var marks: [CornerMark] = []
    let width: CGFloat

    /// As wide as the screen in the design.
    static let size = CGSize(width: 402, height: 300)

    private var scale: CGFloat { width / Self.size.width }

    var body: some View {
        TrackPicture(name: image, aspect: Self.size.width / Self.size.height)
            .frame(width: Self.size.width, height: Self.size.height)
            .overlay {
                ForEach(marks, id: \.number) { mark in
                    PositionBall(position: mark.number)
                        // Part of the picture, so the balls do not grow with the text.
                        .dynamicTypeSize(.large)
                        .scaleEffect(26 / 28)
                        .position(x: mark.x * Self.size.width, y: mark.y * Self.size.height)
                }
                .accessibilityHidden(true)
            }
            .scaleEffect(scale)
            .frame(width: width, height: Self.size.height * scale)
    }
}

extension AppModel {
    /// "The track in Austria, with corners 1, 3 and 4 marked"
    func spokenTrack(of article: Article) -> String {
        let place = library.weekends.first { $0.circuitImage == article.circuitImage }?.spokenName
        let track = place.map { "The track in \($0)" } ?? "The track"
        guard !article.marks.isEmpty else { return track }
        let numbers = article.marks.map { "\($0.number)" }
        let list = numbers.count > 1 ? "\(numbers.dropLast().joined(separator: ", ")) and \(numbers.last ?? "")" : numbers[0]
        return "\(track), with \(numbers.count > 1 ? "corners" : "corner") \(list) marked"
    }
}
