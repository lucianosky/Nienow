//
//  PPTDocumentSource.swift.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import Foundation
import CoreGraphics

final class PPTDocumentSource: DocumentSource {
    init(url: URL) throws {
        throw NSError(domain: "Nienow.PPT", code: 1,
                      userInfo: [NSLocalizedDescriptionKey: "PPT/PPTX ainda não suportado no MVP. Converta para PDF por enquanto."])
    }

    var pageCount: Int { 0 }

    func renderPage(index: Int, targetPixelSize: CGSize, background: CGColor?) throws -> CGImage {
        throw NSError(domain: "Nienow.PPT", code: 2,
                      userInfo: [NSLocalizedDescriptionKey: "N/A"])
    }
}
