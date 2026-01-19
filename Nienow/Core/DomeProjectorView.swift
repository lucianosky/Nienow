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

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.update(view: nsView,
                                   calibration: vm.calibration,
                                   frame: vm.renderedFrame,
                                   redrawToken: vm.redrawToken)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        private var renderer: DomeWarpRenderer?
        private var lastCalibration: DomeCalibration?
        private var lastRedrawToken: UInt64 = 0

        func attach(to mtkView: MTKView) {
            guard let r = DomeWarpRenderer(mtkView: mtkView) else { return }
            self.renderer = r
            self.lastCalibration = nil
        }

        func update(view: MTKView,
                    calibration: DomeCalibration,
                    frame: CGImage?,
                    redrawToken: UInt64) {

            guard let renderer else { return }

            if calibration != lastCalibration {
                lastCalibration = calibration
                let mesh = DomeWarpMesh.makeGrid(subdivX: 80, subdivY: 80, calibration: calibration)
                renderer.updateMesh(mesh)
            }

            if redrawToken != lastRedrawToken {
                lastRedrawToken = redrawToken
                if let frame {
                    renderer.updateTexture(from: frame)
                }
            }

            view.setNeedsDisplay(view.bounds)
        }
    }
}
