//
//    DomeCalibration.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import Foundation
import CoreGraphics
import simd

struct DomeCalibration: Equatable, Codable {
    var normalizedOutputRect: CGRect = CGRect(x: 0, y: 0, width: 1, height: 1)

    var uvOffset: SIMD2<Float> = .zero
    var uvScale: SIMD2<Float> = SIMD2<Float>(1, 1)

    var fisheyeStrength: Float = 1.0
    var preRotateRadians: Float = 0.0
}
