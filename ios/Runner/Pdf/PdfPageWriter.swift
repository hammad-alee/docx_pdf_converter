import CoreGraphics

/// Fills the pages of a PDF from top to bottom.
final class PdfPageWriter: PageArea {
  private(set) var pageCount = 0
  private(set) var usedHeight: CGFloat = 0
  let contentHeight: CGFloat

  private let context: CGContext
  private let setup: PageSetup

  init(context: CGContext, setup: PageSetup) {
    self.context = context
    self.setup = setup
    contentHeight = setup.contentHeight
    beginPage()
  }

  var isEmpty: Bool { usedHeight == 0 }

  /// Does nothing if the current page is still empty.
  func startNewPage() {
    if isEmpty { return }
    finishPage()
    beginPage()
    usedHeight = 0
  }

  func addSpace(_ height: CGFloat) {
    usedHeight += height
  }

  func draw(_ action: @escaping (CGContext) -> Void) {
    context.saveGState()
    action(context)
    context.restoreGState()
  }

  /// Draws some lines of a paragraph below what is already on the page.
  func drawLines(_ range: Range<Int>, of layout: TextLayout) {
    let top = layout.lines[range.lowerBound].top
    let offset = usedHeight - top
    draw { context in
      context.translateBy(x: 0, y: offset)
      layout.draw(range, in: context)
    }
    usedHeight += layout.lines[range.upperBound - 1].bottom - top
  }

  func finishPage() {
    context.restoreGState()
    context.endPDFPage()
  }

  private func beginPage() {
    pageCount += 1
    context.beginPDFPage(nil)
    context.saveGState()
    // A PDF page is measured from its bottom left corner. This moves the origin to the top left
    // corner of the area inside the margins.
    context.translateBy(x: setup.marginLeft, y: setup.height - setup.marginTop)
    context.scaleBy(x: 1, y: -1)
  }
}
