import CoreGraphics
import Foundation

/// The PDF could not be saved, for example because the device is full.
struct PdfWriteError: Error {}

final class PdfGenerator {
  private let fonts = FontLibrary()

  /// Writes `document`, which was read from `source`, to `output` and returns the number of pages.
  /// `onProgress` receives a percentage. It can throw an error to stop.
  func generate(
    _ document: DocxDocument, source: URL, output: URL, onProgress: (Int) throws -> Void
  ) throws -> Int {
    var pageBounds = CGRect(x: 0, y: 0, width: document.pageSetup.width, height: document.pageSetup.height)
    guard let context = CGContext(output as CFURL, mediaBox: &pageBounds, nil) else { throw PdfWriteError() }

    let pages = PdfPageWriter(context: context, setup: document.pageSetup)
    do {
      // A PDF has to be closed properly, also if the conversion is stopped.
      defer {
        pages.finishPage()
        context.closePDF()
      }
      try drawBlocks(document, pages: pages, imageLoader: ImageLoader(docx: source), onProgress: onProgress)
    }

    // Core Graphics doesn't report errors while writing, but an incomplete file can't be opened.
    guard CGPDFDocument(output as CFURL)?.numberOfPages == pages.pageCount else { throw PdfWriteError() }
    return pages.pageCount
  }

  private func drawBlocks(
    _ document: DocxDocument, pages: PdfPageWriter, imageLoader: ImageLoader, onProgress: (Int) throws -> Void
  ) throws {
    let width = document.pageSetup.contentWidth
    let paragraphLayout = ParagraphLayout(
      pageHeight: document.pageSetup.contentHeight, imageLoader: imageLoader, fonts: fonts
    )
    // Each row counts as a step, because a table can be as long as the whole document.
    let stepCount = document.blocks.reduce(0) { count, block in
      if case .table(let table) = block { return count + table.rows.count }
      return count + 1
    }
    var stepsDone = 0
    func onStepDone() throws {
      stepsDone += 1
      try onProgress(stepsDone * 100 / stepCount)
    }

    for block in document.blocks {
      // Frees the temporary objects of each block right away, instead of all of them at the end.
      try autoreleasepool {
        if block.pageBreakBefore { pages.startNewPage() }
        switch block {
        case .paragraph(let paragraph):
          draw(paragraph, layout: paragraphLayout.create(paragraph, availableWidth: width), pages: pages)
          try onStepDone()
        case .table(let table):
          try TableWriter(table, area: pages, availableWidth: width, paragraphLayout: paragraphLayout).draw(onStepDone)
        }
      }
    }
  }

  private func draw(_ paragraph: DocxParagraph, layout: TextLayout, pages: PdfPageWriter) {
    let format = paragraph.format
    // A heading shouldn't be left at the bottom of a page without its text.
    let neededHeight = format.spaceBefore + layout.height + format.spaceAfter + Self.roomForNext
    if format.keepWithNext && !pages.hasRoom(for: neededHeight) { pages.startNewPage() }

    pages.addSpace(format.spaceBefore)
    drawLines(of: layout, pages: pages)
    pages.addSpace(format.spaceAfter)
  }

  /// Draws a paragraph, continuing on the next page whenever the current one is full.
  private func drawLines(of layout: TextLayout, pages: PdfPageWriter) {
    let lines = layout.lines
    var firstLine = 0
    while firstLine < lines.count {
      let top = lines[firstLine].top
      var endLine = firstLine
      while endLine < lines.count && pages.hasRoom(for: lines[endLine].bottom - top) { endLine += 1 }

      // A line taller than a whole page is drawn anyway, or it would be moved on forever.
      if endLine == firstLine && pages.isEmpty { endLine += 1 }

      if endLine > firstLine { pages.drawLines(firstLine..<endLine, of: layout) }
      if endLine < lines.count { pages.startNewPage() }
      firstLine = endLine
    }
  }

  /// About two lines of text.
  private static let roomForNext: CGFloat = 30
}
