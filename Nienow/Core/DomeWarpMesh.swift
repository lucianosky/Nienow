//
//  DomeWarpMesh.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import Foundation
import simd
import CoreGraphics

// Buffer que vai direto pro Metal (tem que bater com o .metal)
struct DomeVertex {
    var position: SIMD2<Float>   // NDC (-1..1)
    var uv: SIMD2<Float>         // 0..1
    var circleUV: SIMD2<Float>   // coords no quadrado menor (0..1) p/ máscara do círculo
}

struct DomeWarpMesh {
    var vertices: [DomeVertex]
    var indices: [UInt16]

    /// Gera uma malha composta por 4 retângulos (tiles) dentro de um círculo,
    /// onde o círculo está dentro do "quadrado menor", e este dentro do "quadrado maior".
    static func makeFourTiles(drawableSize: CGSize,
                              calibration: DomeCalibration,
                              subdiv: Int = 60) -> DomeWarpMesh {

        // Aspecto do drawable (pixels)
        let w = max(1, Float(drawableSize.width))
        let h = max(1, Float(drawableSize.height))

        // Quadrado maior inscrito no retângulo do monitor:
        // Em NDC, Y vai de -1..1 (altura total). Para o quadrado ficar com o mesmo tamanho em pixels,
        // o X precisa ser reduzido pelo fator h/w (quando w>h).
        let squareHalfX: Float = min(1.0, h / w)   // em NDC
        let squareHalfY: Float = 1.0               // em NDC

        // Quadrado menor (escala)
        let innerScale = max(0.05, min(1.0, calibration.innerSquareScale))
        let innerHalfX = squareHalfX * innerScale
        let innerHalfY = squareHalfY * innerScale

        // Círculo inscrito no quadrado menor: raio em NDC
        let circleRadiusX = innerHalfX
        let circleRadiusY = innerHalfY

        // Tile size (em NDC) dentro do círculo (assumindo tiles quadrados por enquanto)
        let tileScale = max(0.05, min(1.0, calibration.tileScale))
        let tileSizeX = circleRadiusX * tileScale * 1.0
        let tileSizeY = circleRadiusY * tileScale * 1.0

        // Distância do centro de cada tile até o centro do círculo
        // para o tile “encostar” perto da borda do círculo.
        let centerOffsetX = max(0, circleRadiusX - tileSizeX * 0.5)
        let centerOffsetY = max(0, circleRadiusY - tileSizeY * 0.5)

        // Helpers
        func ndcFromInnerSquare(x: Float, y: Float) -> SIMD2<Float> {
            // x,y em [-1..1] dentro do quadrado menor
            return SIMD2<Float>(x * innerHalfX, y * innerHalfY)
        }

        func circleUVFromInnerSquare(x: Float, y: Float) -> SIMD2<Float> {
            // x,y em [-1..1] => 0..1 (para máscara do círculo)
            return SIMD2<Float>((x + 1) * 0.5, (y + 1) * 0.5)
        }

        // Aplica uma distorção “achatada” por tile:
        // comprime levemente a largura (tangencial) conforme se aproxima da borda externa do tile.
        func applySquash(local: SIMD2<Float>, outwardAxisIsY: Bool, squash: Float) -> SIMD2<Float> {
            guard squash > 0 else { return local }
            var p = local

            // local coords do tile em [-1..1] (p.x tangencial, p.y radial) ou vice-versa
            // t = 0 no lado interno (perto do centro do círculo), t = 1 no lado externo.
            // Para tiles "baixo" e "cima", outward está em -Y / +Y.
            // Para tiles "direita" e "esquerda", outward está em +X / -X.
            // Aqui a gente assume que local.y é radial (outwardAxisIsY = true), senão local.x é radial.
            let radial = outwardAxisIsY ? p.y : p.x
            let t = (radial + 1) * 0.5 // 0..1

            // Quanto mais externo (t->1), mais comprime o eixo tangencial
            let k = 1.0 - squash * (t * t)

            if outwardAxisIsY {
                p.x *= k
            } else {
                p.y *= k
            }
            return p
        }

        // Rotaciona UV do PDF
        // rot: 0, 90, 180, 270 (graus)
        func rotatedUV(u: Float, v: Float, rot: Int) -> SIMD2<Float> {
            switch rot {
            case 0:   return SIMD2<Float>(u, v)
            case 90:  return SIMD2<Float>(v, 1 - u)
            case 180: return SIMD2<Float>(1 - u, 1 - v)
            case 270: return SIMD2<Float>(1 - v, u)
            default:  return SIMD2<Float>(u, v)
            }
        }

        // Cada tile: (centerX, centerY), rotação UV, e orientação do squash
        struct TileDef {
            var center: SIMD2<Float>
            var rot: Int
            var squashOutwardIsY: Bool
        }

        // Conforme sua especificação:
        // - inferior: 0°
        // - direita: 90°
        // - superior: 180°
        // - esquerda: (você escreveu 90°, mas isso colide com o da direita)
        //   => vou assumir 270° (sentido horário) como o usual.
        let tiles: [TileDef] = [
            TileDef(center: SIMD2<Float>(0, -centerOffsetY), rot: 0,   squashOutwardIsY: true),  // baixo
            TileDef(center: SIMD2<Float>(centerOffsetX, 0),  rot: 90,  squashOutwardIsY: false), // direita
            TileDef(center: SIMD2<Float>(0, centerOffsetY),  rot: 180, squashOutwardIsY: true),  // cima
            TileDef(center: SIMD2<Float>(-centerOffsetX, 0), rot: 270, squashOutwardIsY: false)  // esquerda
        ]

        let s = max(2, subdiv)

        var vertices: [DomeVertex] = []
        var indices: [UInt16] = []

        // Vamos gerar um grid por tile (4 tiles), cada um vira um conjunto de triângulos.
        // Para manter simples: concatenar vertices e índices de cada tile.
        func appendTile(def: TileDef) {
            let baseIndex = vertices.count

            for j in 0..<s {
                let vv = Float(j) / Float(s - 1) // 0..1
                for i in 0..<s {
                    let uu = Float(i) / Float(s - 1) // 0..1

                    // local tile coords em [-1..1]
                    var local = SIMD2<Float>(uu * 2 - 1, vv * 2 - 1)

                    // “Squash” inicial (achatamento)
                    local = applySquash(local: local,
                                        outwardAxisIsY: def.squashOutwardIsY,
                                        squash: calibration.tileSquash)

                    // converte local -> NDC dentro do quadrado menor:
                    // tile ocupa tileSizeX/Y e tem centro em def.center (já em NDC relativo ao centro)
                    let px = def.center.x + local.x * (tileSizeX * 0.5)
                    let py = def.center.y + local.y * (tileSizeY * 0.5)

                    // Precisamos também de coords no quadrado menor (para máscara circular):
                    // innerX/innerY em [-1..1]
                    let innerX = px / innerHalfX
                    let innerY = py / innerHalfY

                    let pos = SIMD2<Float>(px, py)
                    let cUV = circleUVFromInnerSquare(x: innerX, y: innerY)

                    // UV do PDF com rotação por tile
                    let uv = rotatedUV(u: uu, v: vv, rot: def.rot)

                    vertices.append(DomeVertex(position: pos, uv: uv, circleUV: cUV))
                }
            }

            // índices do grid
            for j in 0..<(s - 1) {
                for i in 0..<(s - 1) {
                    let a = UInt16(baseIndex + j * s + i)
                    let b = UInt16(baseIndex + j * s + i + 1)
                    let c = UInt16(baseIndex + (j + 1) * s + i)
                    let d = UInt16(baseIndex + (j + 1) * s + i + 1)
                    indices += [a, c, b, b, c, d]
                }
            }
        }

        tiles.forEach(appendTile)

        return DomeWarpMesh(vertices: vertices, indices: indices)
    }
}
