import CoreGraphics

/// Collects one table while its XML is being read.
final class TableBuilder {
  final class Row {
    var cells: [Cell] = []
    var skippedColumns = 0
    var minHeight: CGFloat = 0
    var isHeader = false
  }

  final class Cell {
    let column: Int
    /// The special parts of the table style the cell belongs to. The first one is the most important.
    let styleParts: [DocxStyles.Style]
    /// The formatting the table style gives the cell, with its `styleParts` already applied.
    let style: DocxStyles.Style
    var properties = CellProperties()
    var blocks: [DocxBlock] = []

    init(column: Int, styleParts: [DocxStyles.Style], tableStyle: DocxStyles.Style) {
      self.column = column
      self.styleParts = styleParts
      style = styleParts.reduce(DocxStyles.Style()) { $0.inheriting($1) }.inheriting(tableStyle)
    }
  }

  var properties = TableProperties()
  var columnWidths: [CGFloat] = []

  private let styles: DocxStyles
  private let pageBreakBefore: Bool
  private var rows: [Row] = []
  private lazy var style = styles.tableStyle(properties.styleId)

  init(styles: DocxStyles, pageBreakBefore: Bool) {
    self.styles = styles
    self.pageBreakBefore = pageBreakBefore
  }

  var currentRow: Row? { rows.last }
  var currentCell: Cell? { currentRow?.cells.last }

  func startRow() {
    rows.append(Row())
  }

  func startCell() {
    guard let row = currentRow else { return }
    let column = row.cells.last.map { $0.column + $0.properties.columnSpan } ?? row.skippedColumns
    row.cells.append(Cell(column: column, styleParts: styleParts(row: rows.count - 1, column: column), tableStyle: style))
  }

  func build() -> DocxTable {
    let table = properties.inheriting(style.table)
    let columnCount = rows.flatMap(\.cells).map { $0.column + $0.properties.columnSpan }.max() ?? 0
    return DocxTable(
      columnWidths: usableColumnWidths(columnCount),
      rows: rows.enumerated().map { index, row in
        DocxRow(
          cells: row.cells.filter { !isCoveredFromAbove($0, row: index) }
            .map { buildCell($0, row: index, table: table, columnCount: columnCount) },
          minHeight: row.minHeight,
          isHeader: row.isHeader
        )
      },
      alignment: table.alignment ?? .start,
      indent: table.indent ?? 0,
      pageBreakBefore: pageBreakBefore
    )
  }

  private func styleParts(row: Int, column: Int) -> [DocxStyles.Style] {
    let look = properties.look
    var names: [String] = []
    if look.firstRow && row == 0 { names.append("firstRow") }
    if look.firstColumn && column == 0 { names.append("firstCol") }
    if look.rowBands {
      let band = look.firstRow ? row - 1 : row
      if band >= 0 { names.append(band % 2 == 0 ? "band1Horz" : "band2Horz") }
    }
    return names.compactMap { style.tableParts[$0] }
  }

  /// Some apps leave out the column widths or write zeros. Then all columns become equally wide.
  private func usableColumnWidths(_ columnCount: Int) -> [CGFloat] {
    if columnWidths.count >= columnCount && columnWidths.allSatisfy({ $0 > 0 }) { return columnWidths }
    return Array(repeating: Self.equalWidth, count: columnCount)
  }

  private func buildCell(_ cell: Cell, row: Int, table: TableProperties, columnCount: Int) -> DocxCell {
    let formatted = cell.properties.inheriting(cell.style.cell)
    var rowSpan = 1
    if cell.properties.merge == .start {
      while row + rowSpan < rows.count && continuesMerge(row: row + rowSpan, column: cell.column) { rowSpan += 1 }
    }
    let isFirstRow = row == 0
    let isLastRow = row + rowSpan == rows.count
    let isFirstColumn = cell.column == 0
    let isLastColumn = cell.column + cell.properties.columnSpan >= columnCount

    // The cell itself decides first, then the parts of the table style, and the table as a whole last.
    // A part such as the first row has edges of its own, which can be inside the table.
    func border(
      isTableEdge: Bool, isPartEdge: Bool,
      edge: KeyPath<BorderProperties, Border?>, inside: KeyPath<BorderProperties, Border?>
    ) -> Border? {
      let border = cell.properties.borders[keyPath: edge]
        ?? cell.styleParts.lazy.compactMap { $0.cell.borders[keyPath: isPartEdge ? edge : inside] }.first
        ?? table.borders[keyPath: isTableEdge ? edge : inside]
      return border.flatMap { $0.width > 0 ? $0 : nil }
    }

    return DocxCell(
      blocks: cell.blocks,
      column: cell.column,
      columnSpan: cell.properties.columnSpan,
      rowSpan: rowSpan,
      background: formatted.background == .transparent ? nil : formatted.background,
      borders: CellBorders(
        left: border(isTableEdge: isFirstColumn, isPartEdge: isFirstColumn, edge: \.left, inside: \.insideVertical),
        top: border(isTableEdge: isFirstRow, isPartEdge: true, edge: \.top, inside: \.insideHorizontal),
        right: border(isTableEdge: isLastColumn, isPartEdge: isLastColumn, edge: \.right, inside: \.insideVertical),
        bottom: border(isTableEdge: isLastRow, isPartEdge: true, edge: \.bottom, inside: \.insideHorizontal)
      ),
      margins: formatted.margins.inheriting(table.margins).cellMargins,
      verticalAlignment: formatted.verticalAlignment ?? .top
    )
  }

  /// True if the cell only exists to continue a merged cell that started in a row above.
  private func isCoveredFromAbove(_ cell: Cell, row: Int) -> Bool {
    guard cell.properties.merge == .continue,
      let start = (0..<row).last(where: { !continuesMerge(row: $0, column: cell.column) })
    else { return false }
    return rows[start].cells.contains { $0.column == cell.column && $0.properties.merge == .start }
  }

  private func continuesMerge(row: Int, column: Int) -> Bool {
    rows[row].cells.contains { $0.column == column && $0.properties.merge == .continue }
  }

  /// Only the proportions matter, because a table that is too wide is made to fit the page.
  private static let equalWidth: CGFloat = 1000
}
