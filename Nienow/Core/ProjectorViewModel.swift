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

    @Published private(set) var renderedFrame: CGImage?
    @Published private(set) var redrawToken: UInt64 = 0
    @Published private(set) var currentPage: Int = 0
    @Published private(set) var pageCount: Int = 0

    private var source: DocumentSource?

    func open(url: URL) async throws {
        let ext = url.pathExtension.lowercased()

        if ext == "pdf" {
            self.source = try PDFDocumentSource(url: url)
        } else {
            throw NSError(domain: "Nienow", code: 0,
                          userInfo: [NSLocalizedDescriptionKey: "Formato não suportado"])
        }

        pageCount = source?.pageCount ?? 0
        currentPage = 0
        try renderCurrentPage()
    }

    func nextPage() {
        guard let source else { return }
        guard currentPage + 1 < source.pageCount else { return }
        currentPage += 1
        try? renderCurrentPage()
    }

    func previousPage() {
        guard currentPage > 0 else { return }
        currentPage -= 1
        try? renderCurrentPage()
    }

    private func renderCurrentPage() throws {
        guard let source else { return }

        renderedFrame = try source.renderPage(
            index: currentPage,
            targetPixelSize: CGSize(width: 2048, height: 2048),
            background: CGColor(gray: 0, alpha: 1)
        )
        redrawToken &+= 1
    }
}
