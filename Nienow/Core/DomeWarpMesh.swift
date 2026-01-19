//
//  DomeWarpMesh.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import Foundation
import simd
import CoreGraphics

struct DomeVertex {
    var position: SIMD2<Float>   // NDC (-1..1)
    var uv: SIMD2<Float>         // 0..1
}

struct DomeWarpMesh {
    var vertices: [DomeVertex]
    var indices: [UInt16]

    static func makeGrid(subdivX: Int,
                         subdivY: Int,
                         calibration: DomeCalibration) -> DomeWarpMesh {

        let sx = max(2, subdivX)
        let sy = max(2, subdivY)

        var verts: [DomeVertex] = []
        verts.reserveCapacity(sx * sy)

        func ndcFromOutput(u: Float, v: Float) -> SIMD2<Float> {
            let r = calibration.normalizedOutputRect
            let outX = Float(r.minX) + u * Float(r.width)
            let outY = Float(r.minY) + v * Float(r.height)

            let x = outX * 2 - 1
            let y = (1 - outY) * 2 - 1
            return SIMD2<Float>(x, y)
        }

        func fisheyeUV(u: Float, v: Float) -> SIMD2<Float> {
            var p = SIMD2<Float>(u * 2 - 1, v * 2 - 1)

            let a = calibration.preRotateRadians
            if a != 0 {
                let c = cos(a), s = sin(a)
                p = SIMD2<Float>(p.x * c - p.y * s, p.x * s + p.y * c)
            }

            let r = simd_length(p)
            if r < 1e-6 {
                var uv = SIMD2<Float>(0.5, 0.5)
                uv = (uv + calibration.uvOffset) * calibration.uvScale
                return uv
            }

            let k = max(0.01, calibration.fisheyeStrength)
            let rp = pow(min(r, 1.0), k)

            let dir = p / r
            let pp = dir * rp

            var uv = (pp + 1) * 0.5
            uv = (uv + calibration.uvOffset) * calibration.uvScale
            return uv
        }

        for j in 0..<sy {
            let v = Float(j) / Float(sy - 1)
            for i in 0..<sx {
                let u = Float(i) / Float(sx - 1)
                verts.append(DomeVertex(position: ndcFromOutput(u: u, v: v),
                                        uv: fisheyeUV(u: u, v: v)))
            }
        }

        var idx: [UInt16] = []
        idx.reserveCapacity((sx - 1) * (sy - 1) * 6)

        for j in 0..<(sy - 1) {
            for i in 0..<(sx - 1) {
                let a = UInt16(j * sx + i)
                let b = UInt16(j * sx + i + 1)
                let c = UInt16((j + 1) * sx + i)
                let d = UInt16((j + 1) * sx + i + 1)
                idx += [a, c, b, b, c, d]
            }
        }

        return DomeWarpMesh(vertices: verts, indices: idx)
    }
}
