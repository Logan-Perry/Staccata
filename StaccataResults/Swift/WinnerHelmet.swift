//
//  WinnerHelmet.swift
//  Staccata
//

import CoreGraphics

/// The helmet picture for a winner: one per driver in the car, in the color of the series.
nonisolated struct WinnerHelmet: Equatable {
    /// Every helmet picture is 4:3 and is drawn this large.
    static let pictureSize = CGSize(width: 322, height: 241.5)

    let imageName: String
    /// The drawn helmets inside the picture, as fractions. The rest is empty space and shadow.
    private let part: CGRect

    init(series: Series, drivers: Int) {
        let name = "helmet-\(series.rawValue.lowercased())"
        switch series {
        case .f1, .indycar:
            imageName = name
            part = CGRect(x: 0.2010, y: 0.0587, width: 0.6239, height: 0.8747)
        case .wec, .imsa, .gtwc:
            if drivers >= 3 {
                imageName = "\(name)-3"
                part = CGRect(x: 0.0428, y: 0.1747, width: 0.9323, height: 0.7173)
            } else {
                imageName = "\(name)-2"
                part = CGRect(x: 0.0945, y: 0.1160, width: 0.8388, height: 0.7773)
            }
        }
    }

    /// The drawn helmets in points, measured from the top left of the picture.
    var box: CGRect {
        CGRect(
            x: part.minX * Self.pictureSize.width, y: part.minY * Self.pictureSize.height,
            width: part.width * Self.pictureSize.width, height: part.height * Self.pictureSize.height
        )
    }
}
