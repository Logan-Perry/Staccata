//
//  TurningHelmet.swift
//  Staccata
//

import MetalKit
import SwiftUI

/// The helmet over the whole onboarding. It is one view that covers the screen, so it can go everywhere.
struct TurningHelmet: View {
    let stage: HelmetStage
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let renderer = stage.motion.renderer {
                HelmetCanvas(renderer: renderer, stage: stage)
                if let sharp = stage.motion.sharp, let outline = renderer.outline {
                    // Without its own shadow, because the one under the turning helmet stays.
                    picture(sharp.pose, sharp.paint)
                        .mask {
                            Image(decorative: outline, scale: 1)
                                .resizable()
                                .interpolation(.high)
                                .frame(width: HelmetPose.size * sharp.pose.scale, height: HelmetPose.size * sharp.pose.scale)
                                .position(sharp.pose.center)
                        }
                }
            } else if stage.motion.hasFailed {
                // Our normal pictures, without the turning.
                TimelineView(.animation) { context in
                    if let (pose, look) = stage.shot(at: context.date) {
                        let paint = look.newPaint ?? look.paint
                        if let colors = HelmetPaint(paint) {
                            picture(pose, colors)
                        } else {
                            picture(pose, HelmetPaint(body: .white, stripe: .white)).colorMultiply(Color(white: 0.7))
                        }
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task { await stage.motion.prepare() }
    }

    private func picture(_ pose: HelmetPose, _ paint: HelmetPaint) -> some View {
        // As large as the turning one, which has less empty space around it.
        PaintedHelmet(paint: paint)
            .frame(width: 356 * pose.scale, height: 267 * pose.scale)
            .opacity(pose.opacity)
            .position(pose.center)
    }
}

private struct HelmetCanvas: UIViewRepresentable {
    let renderer: HelmetRenderer
    let stage: HelmetStage

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: renderer.device)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.colorPixelFormat = .bgra8Unorm
        view.isUserInteractionEnabled = false
        (view.layer as? CAMetalLayer)?.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        renderer.stage = stage
        renderer.reset()
        view.delegate = renderer
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) { renderer.stage = stage }
}

/// Draws the helmet whenever something about it has changed.
final class HelmetRenderer: NSObject, MTKViewDelegate {
    let device: any MTLDevice
    private let commands: any MTLCommandQueue
    private let pipeline: any MTLRenderPipelineState
    private let pictures: HelmetPictures
    var stage: HelmetStage?
    var outline: CGImage? { pictures.outline }

    private var last: (shot: HelmetShot, index: Int)?
    /// How many frames nothing has moved.
    private var stillness = 0

    private init(device: any MTLDevice, commands: any MTLCommandQueue, pipeline: any MTLRenderPipelineState, pictures: HelmetPictures) {
        self.device = device
        self.commands = commands
        self.pipeline = pipeline
        self.pictures = pictures
    }

    /// Everything that takes long, off the main thread. `nil` when the helmet cannot turn on this device.
    static func make() async -> HelmetRenderer? {
        let parts = await Task.detached(priority: .userInitiated) { () -> Parts? in
            guard let device = MTLCreateSystemDefaultDevice(), let commands = device.makeCommandQueue(),
                  let pictures = HelmetPictures(device: device),
                  let library = try? device.makeLibrary(source: HelmetShader.source, options: nil)
            else { return nil }
            let description = MTLRenderPipelineDescriptor()
            description.vertexFunction = library.makeFunction(name: "helmetCorner")
            description.fragmentFunction = library.makeFunction(name: "helmetPaint")
            description.colorAttachments[0].pixelFormat = .bgra8Unorm
            guard let pipeline = try? device.makeRenderPipelineState(descriptor: description) else { return nil }
            return Parts(device: device, commands: commands, pipeline: pipeline, pictures: pictures)
        }.value
        return parts.map { HelmetRenderer(device: $0.device, commands: $0.commands, pipeline: $0.pipeline, pictures: $0.pictures) }
    }

    /// All of these can be used from every thread.
    private nonisolated struct Parts: @unchecked Sendable {
        let device: any MTLDevice, commands: any MTLCommandQueue, pipeline: any MTLRenderPipelineState, pictures: HelmetPictures
    }

    func reset() { last = nil }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { last = nil }

    func draw(in view: MTKView) {
        guard let stage, view.bounds.width > 0 else { return }
        let date = Date.now, found = stage.shot(at: date)
        var shot = HelmetShot()
        if let (pose, look) = found { shot = Self.shot(pose, look, size: view.drawableSize, scale: view.drawableSize.width / view.bounds.width) }
        guard let picture = pictures.texture(at: found?.pose.angle ?? 0) else { return }

        let isSame = last?.shot == shot && last?.index == picture.index
        stillness = isSame ? stillness + 1 : 0
        stage.motion.settle(found, stillness: stillness)
        guard !isSame, let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let buffer = commands.makeCommandBuffer(), let encoder = buffer.makeRenderCommandEncoder(descriptor: pass)
        else { return }
        last = (shot, picture.index)
        if found != nil {
            encoder.setRenderPipelineState(pipeline)
            encoder.setVertexBytes(&shot, length: MemoryLayout<HelmetShot>.stride, index: 0)
            encoder.setFragmentBytes(&shot, length: MemoryLayout<HelmetShot>.stride, index: 0)
            encoder.setFragmentTexture(picture.texture, index: 0)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        }
        encoder.endEncoding()
        buffer.present(drawable)
        buffer.commit()
    }

    private static func shot(_ pose: HelmetPose, _ look: HelmetLook, size: CGSize, scale: CGFloat) -> HelmetShot {
        func color(_ tones: [HelmetTone]?, _ index: Int) -> SIMD4<Float> { SIMD4(tones?[index].linear ?? .zero, 1) }
        var shot = HelmetShot()
        shot.place = SIMD4(Float(pose.center.x * scale), Float(pose.center.y * scale), Float(HelmetPose.size * pose.scale * scale), 0)
        shot.screen = SIMD4(Float(size.width), Float(size.height), 0, 0)
        shot.body = color(look.paint, 0)
        shot.stripe = color(look.paint, 1)
        var wash = -1.0
        if look.newPaint != nil, look.isFade {
            shot.body = simd_mix(shot.body, color(look.newPaint, 0), SIMD4(repeating: Float(look.wash)))
            shot.stripe = simd_mix(shot.stripe, color(look.newPaint, 1), SIMD4(repeating: Float(look.wash)))
        } else if look.newPaint != nil {
            shot.newBody = color(look.newPaint, 0)
            shot.newStripe = color(look.newPaint, 1)
            wash = look.wash
        }
        shot.look = SIMD4(Float(wash), Float(look.light), Float(look.beam ?? -1000), Float(pose.opacity))
        shot.shadow = SIMD4(Float(look.shadow), 262, 436, 0)
        return shot
    }
}
