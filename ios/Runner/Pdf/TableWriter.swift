import CoreGraphics

/// Draws a table row by row, and continues it on the next page whenever the current one is full.
final class TableWriter {
  private let table: DocxTable
  private let area: PageArea
  private let paragraphLayout: ParagraphLayout

  /// The left side of each column, and the right side of the last one.
  private let columnEdges: [CGFloat]
  private let headerRows: [DocxRow]

  /// Cells that aren't finished yet. Merged cells stay open for several rows.
  private var openCells: [OpenCell] = []

  /// Where the rows start on this page, which is below the header rows if they are repeated.
  private var pageTop: CGFloat = 0

  private lazy var repeatedHeaderHeight = measureHeader()

  private final class OpenCell {
    let cell: DocxCell
    let left: CGFloat
    let right: CGFloat
    let content: CellContent
    /// Where the cell starts on this page.
    var top: CGFloat
    var rowsLeft: Int
    /// How much of the content is on earlier pages.
    var drawnHeight: CGFloat = 0

    init(_ cell: DocxCell, left: CGFloat, right: CGFloat, content: CellContent, top: CGFloat) {
      self.cell = cell
      self.left = left
      self.right = right
      self.content = content
      self.top = top
      rowsLeft = cell.rowSpan
    }

    var remainingHeight: CGFloat { content.height - drawnHeight + cell.margins.top + cell.margins.bottom }
  }

  /// The part of a cell that is drawn on one page. `start` and `end` say which part of the content that is.
  private struct CellPart {
    let cell: DocxCell
    let content: CellContent
    let frame: CGRect
    let start: CGFloat
    let end: CGFloat
    let contentTop: CGFloat
  }

  init(_ table: DocxTable, area: PageArea, availableWidth: CGFloat, paragraphLayout: ParagraphLayout) {
    self.table = table
    self.area = area
    self.paragraphLayout = paragraphLayout
    let header = Array(table.rows.prefix { $0.isHeader })
    headerRows = header.count < table.rows.count ? header : []

    let totalWidth = table.columnWidths.reduce(0, +)
    let scale = totalWidth > availableWidth ? availableWidth / totalWidth : 1
    let spaceLeft = max(0, availableWidth - totalWidth)
    let left: CGFloat
    switch table.alignment {
    case .start, .justified: left = min(max(table.indent, 0), spaceLeft)
    case .center: left = spaceLeft / 2
    case .end: left = spaceLeft
    }
    columnEdges = table.columnWidths.reduce(into: [left]) { edges, width in
      edges.append(edges[edges.count - 1] + width * scale)
    }
  }

  /// Runs `onRowDone` after each row.
  func draw(_ onRowDone: () throws -> Void) rethrows {
    for (index, row) in table.rows.enumerated() {
      drawRow(row, repeatHeader: index >= headerRows.count)
      try onRowDone()
    }
    // A damaged table can end while a merged cell is still open.
    closeCells { _ in true }
  }

  private func drawRow(_ row: DocxRow, repeatHeader: Bool) {
    openCells += row.cells.map(openCell)

    var height = rowHeight(minHeight: row.minHeight)
    while !area.hasRoom(for: height) {
      // A row is kept together if it fits on a page. Otherwise it is split between lines of text.
      let isPageFresh = area.usedHeight == pageTop
      let isMoved = !isPageFresh && height <= area.contentHeight - headerHeight(repeatHeader)
      if !isMoved { area.addSpace(area.contentHeight - area.usedHeight) }
      drawCells(openCells.filter { $0.top < area.usedHeight }, isEnd: false)
      startNewPage(repeatHeader: repeatHeader)
      height = rowHeight(minHeight: isMoved ? row.minHeight : 0)
    }

    area.addSpace(height)
    openCells.forEach { $0.rowsLeft -= 1 }
    closeCells { $0.rowsLeft <= 0 }
  }

  /// The room needed by all cells that end in this row.
  private func rowHeight(minHeight: CGFloat) -> CGFloat {
    let needed = openCells.filter { $0.rowsLeft == 1 }.map { $0.remainingHeight - (area.usedHeight - $0.top) }.max() ?? 0
    return max(needed, min(minHeight, area.contentHeight / 2), 0)
  }

  private func startNewPage(repeatHeader: Bool) {
    area.startNewPage()
    if headerHeight(repeatHeader) > 0 { headerWriter(for: area).draw {} }
    pageTop = area.usedHeight
    openCells.forEach { $0.top = pageTop }
  }

  private func openCell(_ cell: DocxCell) -> OpenCell {
    let left = columnEdges[cell.column]
    let right = columnEdges[min(cell.column + cell.columnSpan, columnEdges.count - 1)]
    let contentWidth = max(right - left - cell.margins.left - cell.margins.right, Self.minContentWidth)
    let content = CellContent(cell.blocks, width: contentWidth, paragraphLayout: paragraphLayout)
    return OpenCell(cell, left: left, right: right, content: content, top: area.usedHeight)
  }

  private func closeCells(where isDone: (OpenCell) -> Bool) {
    drawCells(openCells.filter(isDone), isEnd: true)
    openCells.removeAll(where: isDone)
  }

  /// Draws cells from their top down to where the page is filled now. With `isEnd`, nothing of them is left after this.
  private func drawCells(_ cells: [OpenCell], isEnd: Bool) {
    // Worked out first, because a nested table is only drawn later.
    let parts = cells.map { nextPart(of: $0, isEnd: isEnd) }
    area.draw { context in
      parts.forEach { Self.drawBackgroundAndContent($0, in: context) }
      // Borders come last, because the background of the next cell would cover half of them.
      parts.forEach { Self.drawBorders($0, in: context) }
    }
  }

  private func nextPart(of open: OpenCell, isEnd: Bool) -> CellPart {
    let cell = open.cell
    let frame = CGRect(x: open.left, y: open.top, width: open.right - open.left, height: area.usedHeight - open.top)
    let room = frame.height - cell.margins.top - cell.margins.bottom
    let start = open.drawnHeight
    let end = isEnd ? open.content.height : open.content.findBreak(from: start, room: room, force: open.top == pageTop)
    open.drawnHeight = end

    var shift: CGFloat = 0
    if isEnd && start == 0 {
      switch cell.verticalAlignment {
      case .top: shift = 0
      case .center: shift = max(0, (room - end) / 2)
      case .bottom: shift = max(0, room - end)
      }
    }
    return CellPart(
      cell: cell, content: open.content, frame: frame, start: start, end: end,
      contentTop: open.top + cell.margins.top + shift
    )
  }

  private static func drawBackgroundAndContent(_ part: CellPart, in context: CGContext) {
    if let background = part.cell.background {
      context.setFillColor(background.cgColor)
      context.fill(part.frame)
    }
    context.saveGState()
    context.translateBy(x: part.frame.minX + part.cell.margins.left, y: part.contentTop)
    part.content.draw(in: context, from: part.start, to: part.end)
    context.restoreGState()
  }

  private static func drawBorders(_ part: CellPart, in context: CGContext) {
    let frame = part.frame
    let borders = part.cell.borders
    let topLeft = CGPoint(x: frame.minX, y: frame.minY)
    let topRight = CGPoint(x: frame.maxX, y: frame.minY)
    let bottomLeft = CGPoint(x: frame.minX, y: frame.maxY)
    let bottomRight = CGPoint(x: frame.maxX, y: frame.maxY)
    drawLine(borders.left, from: topLeft, to: bottomLeft, in: context)
    drawLine(borders.right, from: topRight, to: bottomRight, in: context)
    drawLine(borders.top, from: topLeft, to: topRight, in: context)
    drawLine(borders.bottom, from: bottomLeft, to: bottomRight, in: context)
  }

  private static func drawLine(_ border: Border?, from start: CGPoint, to end: CGPoint, in context: CGContext) {
    guard let border else { return }
    context.setStrokeColor(border.color.cgColor)
    context.setLineWidth(border.width)
    context.setLineCap(.square) // Square ends close the corners between two lines.
    context.strokeLineSegments(between: [start, end])
  }

  /// The height of the repeated header rows, or 0 if they aren't repeated.
  private func headerHeight(_ repeatHeader: Bool) -> CGFloat { repeatHeader ? repeatedHeaderHeight : 0 }

  private func measureHeader() -> CGFloat {
    if headerRows.isEmpty { return 0 }
    let measured = RecordedArea()
    headerWriter(for: measured).draw {}
    // A very high header would leave no room for the rows themselves.
    return measured.usedHeight <= area.contentHeight / 3 ? measured.usedHeight : 0
  }

  private func headerWriter(for area: PageArea) -> TableWriter {
    var header = table
    header.rows = headerRows
    header.alignment = .start
    header.indent = columnEdges[0]
    return TableWriter(header, area: area, availableWidth: columnEdges[columnEdges.count - 1], paragraphLayout: paragraphLayout)
  }

  private static let minContentWidth: CGFloat = 5
}
