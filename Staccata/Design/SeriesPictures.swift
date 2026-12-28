//
//  SeriesPictures.swift
//  Staccata
//

import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

nonisolated extension EnvironmentValues {
    /// The person's own colors for the series.
    @Entry var seriesPalette = SeriesPalette()
}

nonisolated extension Series {
    /// The series whose color a track or number is drawn in.
    init(picture name: String) {
        let word = name.split(separator: "-").last.map(String.init) ?? ""
        self = switch word {
        case "blue", "wec", "interlagos": .wec
        case "green", "imsa", "glen", "31": .imsa
        case "purple", "indycar", "indy", "2": .indycar
        case "sky", "nascar": .nascar
        case "gold", "gtwc", "spa": .gtwc
        default: .f1
        }
    }
}

/// Our pictures in the person's own colors.
///
/// Every pixel in them is a gray plus an amount of the series color. A matrix swaps only that color, so the light
/// and the shadows stay.
nonisolated final class SeriesPictures: @unchecked Sendable {
    static let shared = SeriesPictures()

    /// Both of these can be used from every thread.
    private let cache = NSCache<NSString, UIImage>()
    /// Without a color space it works with the numbers as they are, and not in linear light.
    private let context: CIContext
    @MainActor private var running: [String: Task<UIImage?, Never>] = [:]

    private init() {
        var options: [CIContextOption: Any] = [.workingColorSpace: NSNull(), .cacheIntermediates: false]
        #if WIDGETS
        // An extension has very little memory, and the graphics chip needs a lot of it before it draws anything.
        options[.useSoftwareRenderer] = true
        cache.totalCostLimit = 6 << 20
        #else
        cache.totalCostLimit = 160 << 20
        #endif
        context = CIContext(options: options)
    }

    private func key(_ name: String, _ color: SeriesColor) -> String { "\(name) \(color.hex)" }

    func cached(_ name: String, in color: SeriesColor) -> UIImage? { cache.object(forKey: key(name, color) as NSString) }

    /// The picture in another color, made here and now.
    func picture(_ name: String, of series: Series, in color: SeriesColor) -> UIImage? {
        if let done = cached(name, in: color) { return done }
        return autoreleasepool {
            guard let original = UIImage(named: name), let source = original.cgImage,
                  let result = recolor(source, from: series.defaultSwatch.color, to: color) else { return nil }
            let picture = UIImage(cgImage: result, scale: original.scale, orientation: original.imageOrientation)
            cache.setObject(picture, forKey: key(name, color) as NSString, cost: result.bytesPerRow * result.height)
            return picture
        }
    }

    /// The same, off the main thread. Many rows can ask for one picture, which is only made once.
    @MainActor
    func load(_ name: String, of series: Series, in color: SeriesColor) async -> UIImage? {
        if let done = cached(name, in: color) { return done }
        let key = key(name, color)
        if let task = running[key] { return await task.value }
        let task = Task.detached(priority: .userInitiated) { self.picture(name, of: series, in: color) }
        running[key] = task
        let picture = await task.value
        running[key] = nil
        return picture
    }

    func recolor(_ image: CGImage, from old: SeriesColor, to new: SeriesColor) -> CGImage? {
        let a = [old.red, old.green, old.blue], b = [new.red, new.green, new.blue]
        let s1 = a.reduce(0, +), s2 = a.reduce(0) { $0 + $1 * $1 }
        let d = 3 * s2 - s1 * s1
        // Only a gray has no color to swap.
        guard d > 1e-6 else { return image }
        func row(_ index: Int) -> CIVector {
            let values = (0..<3).map { column in ((s2 - s1 * a[column]) + b[index] * (3 * a[column] - s1)) / d }
            return CIVector(x: values[0], y: values[1], z: values[2], w: 0)
        }
        let filter = CIFilter.colorMatrix()
        filter.inputImage = CIImage(cgImage: image, options: [.colorSpace: NSNull()])
        filter.rVector = row(0)
        filter.gVector = row(1)
        filter.bVector = row(2)
        guard let output = filter.outputImage, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        #if WIDGETS
        defer { context.clearCaches() }
        #endif
        return context.createCGImage(output, from: output.extent, format: .RGBA8, colorSpace: space)
    }
}

#if !WIDGETS
/// A picture in the color of its series. A new color fades over the old one.
struct SeriesPicture<Content: View>: View {
    private struct Shown {
        let key: String
        /// `nil` for the original.
        let image: UIImage?
    }

    let name: String
    let series: Series
    /// Sizes the picture.
    @ViewBuilder let content: (Image) -> Content
    @State private var shown: Shown?
    @Environment(\.seriesPalette) private var palette

    var body: some View {
        let color = palette.custom(series), key = "\(name) \(color?.hex ?? "")"
        ZStack {
            if let picture = shown ?? ready(key, color) {
                content(picture.image.map(Image.init(uiImage:)) ?? Image(name)).id(picture.key).transition(.opacity)
            } else {
                // Keeps the room, without showing the wrong color first.
                content(Image(name)).hidden()
            }
        }
        .task(id: key) {
            if shown?.key == key { return }
            if shown == nil, let picture = ready(key, color) {
                shown = picture
                return
            }
            var image: UIImage?
            if let color { image = await SeriesPictures.shared.load(name, of: series, in: color) }
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.25)) { shown = Shown(key: key, image: image) }
        }
    }

    private func ready(_ key: String, _ color: SeriesColor?) -> Shown? {
        guard let color else { return Shown(key: key, image: nil) }
        return SeriesPictures.shared.cached(name, in: color).map { Shown(key: key, image: $0) }
    }
}

/// The big helmet of a series, with a white stripe.
struct SeriesHelmet: View {
    let series: Series

    var body: some View {
        ZStack {
            SeriesPicture(name: "helmet-body-\(series.helmetBody)", series: series) { $0.resizable().scaledToFit() }
            Image("helmet-stripe-white").resizable().scaledToFit()
        }
        .accessibilityHidden(true)
    }
}
#endif
