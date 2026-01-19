//
//  ProjectorViewModel.swift
//  Nienow
//
//  Created by Luciano Sclovsky on 15/01/26.
//

import Foundation
import CoreGraphics

@MainActor
final class ProjectorViewModel: ObservableObject {
    @Published var calibration = DomeCalibration() {
        didSet { redrawToken &+= 1 }
    }
    @Published var currentPage: Int = 0
    @Published private(set) var renderedFrame: CGImage?
    @Published private(set) var redrawToken: UInt64 = 0

    private var source: DocumentSource?

    func open(url: URL) async throws {
        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {
            self.source = try PDFDocumentSource(url: url)
        } else if ext == "ppt" || ext == "pptx" {
            self.source = try PPTDocumentSource(url: url)
        } else {
            throw NSError(domain: "Nienow", code: 0,
                          userInfo: [NSLocalizedDescriptionKey: "Formato não suportado: \(ext)"])
        }

        currentPage = 0
        renderedFrame = try renderCurrentPage(target: CGSize(width: 2048, height: 2048))
        redrawToken &+= 1
    }

    func renderCurrentPage(target: CGSize) throws -> CGImage {
        guard let source else {
            throw NSError(domain: "Nienow", code: 10,
                          userInfo: [NSLocalizedDescriptionKey: "Nenhum documento aberto"])
        }
        return try source.renderPage(index: currentPage,
                                     targetPixelSize: target,
                                     background: CGColor(gray: 0, alpha: 1))
    }
}
