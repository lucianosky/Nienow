import Foundation
import CoreGraphics

protocol DocumentSource {
    var pageCount: Int { get }
    func renderPage(index: Int,
                    targetPixelSize: CGSize,
                    background: CGColor?) throws -> CGImage
}
