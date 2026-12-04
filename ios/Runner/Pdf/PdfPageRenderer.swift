import UIKit

/// Turns pages of a PDF into images, so they can be shown on screen.
struct PdfPageRenderer {
  /// Returns a page (starting at 0) as a JPEG that is `width` pixels wide, or nil if the PDF can't be read.
  func render(_ pdf: URL, index: Int, width: Int) -> Data? {
    // The pages of a PDF are numbered from 1.
    guard let page = CGPDFDocument(pdf as CFURL)?.page(at: index + 1) else { return nil }
    let bounds = page.getBoxRect(.mediaBox)
    let scale = CGFloat(width) / bounds.width
    let size = CGSize(width: CGFloat(width), height: (bounds.height * scale).rounded())

    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: Self.jpegQuality) { renderer in
      let context = renderer.cgContext
      context.setFillColor(gray: 1, alpha: 1) // A PDF page has no background of its own.
      context.fill(CGRect(origin: .zero, size: size))
      // A PDF is measured from the bottom up, and an image from the top down.
      context.translateBy(x: 0, y: size.height)
      context.scaleBy(x: scale, y: -scale)
      context.drawPDFPage(page)
    }
  }

  private static let jpegQuality = 0.95
}
