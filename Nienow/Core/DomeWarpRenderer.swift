//
//  DomeWarpRenderer.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import Foundation
import Metal
import MetalKit
import CoreGraphics

final class DomeWarpRenderer: NSObject, MTKViewDelegate {

    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    private let sampler: MTLSamplerState

    private var vertexBuffer: MTLBuffer?
    private var indexBuffer: MTLBuffer?
    private var indexCount: Int = 0

    private var texture: MTLTexture?

    // para mesh
    private var lastDrawableSize: CGSize = .zero

    init?(mtkView: MTKView) {
        guard let dev = MTLCreateSystemDefaultDevice(),
              let q = dev.makeCommandQueue()
        else { return nil }

        self.device = dev
        self.queue = q

        mtkView.device = dev
        mtkView.colorPixelFormat = .bgra8Unorm
        mtkView.framebufferOnly = false
        mtkView.enableSetNeedsDisplay = true
        mtkView.isPaused = true

        let library = dev.makeDefaultLibrary()
        let vfn = library?.makeFunction(name: "domeVertex")
        let ffn = library?.makeFunction(name: "domeFragment")

        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = vfn
        desc.fragmentFunction = ffn
        desc.colorAttachments[0].pixelFormat = mtkView.colorPixelFormat

        do {
            self.pipeline = try dev.makeRenderPipelineState(descriptor: desc)
        } catch {
            return nil
        }

        let sampDesc = MTLSamplerDescriptor()
        sampDesc.minFilter = .linear
        sampDesc.magFilter = .linear
        sampDesc.sAddressMode = .clampToEdge
        sampDesc.tAddressMode = .clampToEdge
        self.sampler = dev.makeSamplerState(descriptor: sampDesc)!

        super.init()
        mtkView.delegate = self
    }

    func updateMesh(_ mesh: DomeWarpMesh) {
        let vSize = mesh.vertices.count * MemoryLayout<DomeVertex>.stride
        self.vertexBuffer = device.makeBuffer(bytes: mesh.vertices, length: vSize, options: .storageModeShared)

        let iSize = mesh.indices.count * MemoryLayout<UInt16>.stride
        self.indexBuffer = device.makeBuffer(bytes: mesh.indices, length: iSize, options: .storageModeShared)

        self.indexCount = mesh.indices.count
    }

    func updateTexture(from cgImage: CGImage) {
        let loader = MTKTextureLoader(device: device)
        do {
            self.texture = try loader.newTexture(cgImage: cgImage, options: [
                MTKTextureLoader.Option.SRGB : false
            ])
        } catch {
            self.texture = nil
        }
    }

    func setDrawableSize(_ size: CGSize) {
        self.lastDrawableSize = size
    }

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let rpd = view.currentRenderPassDescriptor,
              let vb = vertexBuffer,
              let ib = indexBuffer,
              let tex = texture,
              let cmd = queue.makeCommandBuffer(),
              let enc = cmd.makeRenderCommandEncoder(descriptor: rpd)
        else { return }

        enc.setRenderPipelineState(pipeline)
        enc.setVertexBuffer(vb, offset: 0, index: 0)
        enc.setFragmentTexture(tex, index: 0)
        enc.setFragmentSamplerState(sampler, index: 0)

        enc.drawIndexedPrimitives(type: .triangle,
                                 indexCount: indexCount,
                                 indexType: .uint16,
                                 indexBuffer: ib,
                                 indexBufferOffset: 0)

        enc.endEncoding()
        cmd.present(drawable)
        cmd.commit()
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        self.lastDrawableSize = size
    }
}
