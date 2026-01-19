//
//    DomeCalibration.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import Foundation
import CoreGraphics

struct DomeCalibration: Equatable, Codable {
    /// 1.0 = quadrado menor igual ao quadrado maior; menor que 1 reduz.
    var innerSquareScale: Float = 1.0

    /// Escala relativa dos 4 tiles dentro do círculo (0.2 .. 1.0 típico)
    var tileScale: Float = 0.55

    /// Distorção “achatada” leve (0 = sem distorção).
    var tileSquash: Float = 0.12
}
