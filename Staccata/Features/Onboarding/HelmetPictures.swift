//
//  HelmetPictures.swift
//  Staccata
//

import Accelerate
import Foundation
import ImageIO
import Metal

/// The 48 pictures of the helmet that turns, one for every 7.5 degrees. Only the ones near the current side are in
/// memory, and they are read off the main thread.
///
/// Everything that changes is behind the lock, because two threads load while the main thread draws.
nonisolated final class HelmetPictures: @unchecked Sendable {
    static let count = 48
    private static let size = 1024
    static let step = 360.0 / Double(count)
    /// How many are kept on both sides of the current one. One is 1 MB.
    private static let reach = 6

    /// The outline of the helmet at the front, without a shadow.
    let outline: CGImage?

    private let device: any MTLDevice
    private let lock = NSLock()
    private let queue = DispatchQueue(label: "helmet-pictures", qos: .userInitiated, attributes: .concurrent)
    private var textures: [Int: any MTLTexture] = [:]
    private var loading: Set<Int> = []
    private var workers = 0
    private var wanted = 0
    /// Which way it turns. The pictures ahead come first.
    private var ahead = 1

    /// `nil` when the pictures are missing or cannot be read.
    init?(device: any MTLDevice) {
        self.device = device
        guard let plane = Self.numbers(0), let first = Self.texture(plane, on: device) else { return nil }
        outline = Self.outline(plane)
        textures[0] = first
    }

    /// How many are in memory.
    var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return textures.count
    }

    static func index(of angle: Double) -> Int {
        let index = Int((angle / step).rounded()) % count
        return index < 0 ? index + count : index
    }

    private static func distance(_ a: Int, _ b: Int) -> Int {
        let way = abs(a - b) % count
        return min(way, count - way)
    }

    /// The picture for this side, or the nearest one that is ready.
    func texture(at angle: Double) -> (index: Int, texture: any MTLTexture)? {
        let index = Self.index(of: angle)
        lock.lock()
        defer { lock.unlock() }
        if index != wanted {
            let way = (index - wanted + Self.count) % Self.count
            ahead = way <= Self.count / 2 ? 1 : -1
            wanted = index
        }
        for _ in workers..<2 where next() != nil {
            workers += 1
            queue.async { self.work() }
        }
        return textures.min { Self.distance($0.key, index) < Self.distance($1.key, index) }.map { ($0.key, $0.value) }
    }

    /// The missing picture that is needed first. Only inside the lock.
    private func next() -> Int? {
        for distance in 0...Self.reach {
            for side in distance == 0 ? [0] : [ahead * distance, -ahead * distance] {
                let index = (wanted + side + Self.count) % Self.count
                if textures[index] == nil, !loading.contains(index) { return index }
            }
        }
        return nil
    }

    private func work() {
        while true {
            lock.lock()
            guard let index = next() else {
                workers -= 1
                lock.unlock()
                return
            }
            loading.insert(index)
            lock.unlock()

            let texture = Self.numbers(index).flatMap { Self.texture($0, on: device) }

            lock.lock()
            loading.remove(index)
            guard let texture else {
                // The nearest other one stays. Trying again at once would not end.
                workers -= 1
                lock.unlock()
                return
            }
            textures[index] = texture
            for old in textures.keys where Self.distance(old, wanted) > Self.reach + 1 && old != index { textures[old] = nil }
            lock.unlock()
        }
    }

    /// The bytes as they are in the file, because they are numbers and not colors.
    private static func numbers(_ index: Int) -> [UInt8]? {
        autoreleasepool {
            guard let url = Bundle.main.url(forResource: String(format: "helmet-turn-%02d", index), withExtension: "webp"),
                  let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary),
                  image.width == size, image.height == size, image.bitsPerComponent == 8,
                  let data = image.dataProvider?.data, let bytes = CFDataGetBytePtr(data)
            else { return nil }
            var plane = [UInt8](repeating: 0, count: size * size)
            let isDone = plane.withUnsafeMutableBytes { plane in
                var from = vImage_Buffer(
                    data: UnsafeMutableRawPointer(mutating: bytes), height: vImagePixelCount(size), width: vImagePixelCount(size), rowBytes: image.bytesPerRow
                )
                var to = vImage_Buffer(data: plane.baseAddress, height: vImagePixelCount(size), width: vImagePixelCount(size), rowBytes: size)
                switch image.bitsPerPixel {
                // The picture is gray, so the second byte is right in every order.
                case 32: return vImageExtractChannel_ARGB8888(&from, &to, 1, vImage_Flags(kvImageNoFlags)) == kvImageNoError
                case 24:
                    var rest = [UInt8](repeating: 0, count: size * size), more = rest
                    return rest.withUnsafeMutableBytes { rest in
                        more.withUnsafeMutableBytes { more in
                            var a = to, b = to
                            a.data = rest.baseAddress
                            b.data = more.baseAddress
                            return vImageConvert_RGB888toPlanar8(&from, &to, &a, &b, vImage_Flags(kvImageNoFlags)) == kvImageNoError
                        }
                    }
                default: return false
                }
            }
            return isDone ? plane : nil
        }
    }

    private static func texture(_ plane: [UInt8], on device: any MTLDevice) -> (any MTLTexture)? {
        let description = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r8Unorm, width: size, height: size, mipmapped: false)
        guard let texture = device.makeTexture(descriptor: description) else { return nil }
        texture.replace(region: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0, withBytes: plane, bytesPerRow: size)
        return texture
    }

    /// The part at the bottom right, as a picture that is only transparent or not.
    private static func outline(_ plane: [UInt8]) -> CGImage? {
        let half = size / 2
        let rows = (half..<size).flatMap { plane[($0 * size + half)..<(($0 + 1) * size)] }
        // Black, with these numbers as its alpha.
        let pixels = rows.flatMap { [0, 0, 0, $0] as [UInt8] }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(
            width: half, height: half, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: half * 4, space: space,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider,
            decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }
}
