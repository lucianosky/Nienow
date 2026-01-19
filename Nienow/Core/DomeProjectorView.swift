//
//  DomeProjectorView.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import SwiftUI
import MetalKit

struct DomeProjectorView: NSViewRepresentable {
    @ObservedObject var vm: ProjectorViewModel

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView()
        context.coordinator.attach(to: view)
        return view
    }

    @MainActor
    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.update(view: nsView, vm: vm)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        private var renderer: DomeWarpRenderer?
        private var lastCalibration: DomeCalibration?
        private var lastRedrawToken: UInt64 = 0
        private var lastDrawableSize: CGSize = .zero

        func attach(to mtkView: MTKView) {
            guard let r = DomeWarpRenderer(mtkView: mtkView) else { return }
            self.renderer = r
            self.lastCalibration = nil
            self.lastDrawableSize = mtkView.drawableSize
            // Mesh será criada no update()
        }

        @MainActor
        func update(view: MTKView, vm: ProjectorViewModel) {
            guard let renderer else { return }

            let ds = view.drawableSize
            let sizeChanged = ds != lastDrawableSize
            if sizeChanged { lastDrawableSize = ds }

            if vm.calibration != lastCalibration || sizeChanged {
                lastCalibration = vm.calibration
                let mesh = DomeWarpMesh.makeFourTiles(drawableSize: ds,
                                                      calibration: vm.calibration,
                                                      subdiv: 60)
                renderer.updateMesh(mesh)
            }

            if vm.redrawToken != lastRedrawToken {
                lastRedrawToken = vm.redrawToken
                if let frame = vm.renderedFrame {
                    renderer.updateTexture(from: frame)
                }
            }

            view.setNeedsDisplay(view.bounds)
        }
    }
}
