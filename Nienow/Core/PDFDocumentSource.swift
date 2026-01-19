//
//  PDFDocumentSource.swift.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import Foundation
import PDFKit
import CoreGraphics

final class PDFDocumentSource: DocumentSource {
    private let document: PDFDocument

    init(url: URL) throws {
        // Diagnóstico rápido
        let readable = FileManager.default.isReadableFile(atPath: url.path)

        guard let doc = PDFDocument(url: url) else {
            throw NSError(domain: "Nienow.PDF", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Não foi possível abrir o PDF",
                "url": url.absoluteString,
                "path": url.path,
                "isReadableFile": readable
            ])
        }
        self.document = doc
    }

    var pageCount: Int { document.pageCount }

    func renderPage(index: Int,
                    targetPixelSize: CGSize,
                    background: CGColor? = CGColor(gray: 0, alpha: 1)) throws -> CGImage {
        guard let page = document.page(at: index) else {
            throw NSError(domain: "Nienow.PDF", code: 2,
                          userInfo: [NSLocalizedDescriptionKey: "Página inválida"])
        }

        let rect = page.bounds(for: .mediaBox)

        let scaleX = targetPixelSize.width / rect.width
        let scaleY = targetPixelSize.height / rect.height
        let scale = min(scaleX, scaleY)

        let width = max(1, Int(rect.width * scale))
        let height = max(1, Int(rect.height * scale))

        let cs = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGImageAlphaInfo.premultipliedLast.rawValue

        guard let ctx = CGContext(data: nil,
                                  width: width,
                                  height: height,
                                  bitsPerComponent: 8,
                                  bytesPerRow: 0,
                                  space: cs,
                                  bitmapInfo: bitmapInfo) else {
            throw NSError(domain: "Nienow.PDF", code: 3,
                          userInfo: [NSLocalizedDescriptionKey: "Falha criando CGContext"])
        }

        if let bg = background {
            ctx.setFillColor(bg)
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }

        // Desenho correto (flip em Y)
        ctx.saveGState()
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: scale, y: -scale)

        page.draw(with: .mediaBox, to: ctx)
        ctx.restoreGState()

        guard let img = ctx.makeImage() else {
            throw NSError(domain: "Nienow.PDF", code: 4,
                          userInfo: [NSLocalizedDescriptionKey: "Falha gerando CGImage"])
        }
        return img
    }
}
