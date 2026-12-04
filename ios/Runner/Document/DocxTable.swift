import CoreGraphics

struct DocxTable {
  var columnWidths: [CGFloat]
  var rows: [DocxRow]
  var alignment: TextAlignment
  /// Moves the table away from the left margin.
  var indent: CGFloat
  var pageBreakBefore: Bool
}

struct DocxRow {
  var cells: [DocxCell]
  var minHeight: CGFloat
  /// A header row is repeated at the top of every page the table continues on.
  var isHeader: Bool
}

/// A cell starts at `column` and can cover several columns and rows. Only the row it starts in contains it.
struct DocxCell {
  var blocks: [DocxBlock]
  var column: Int
  var columnSpan: Int
  var rowSpan: Int
  var background: Color?
  var borders: CellBorders
  var margins: CellMargins
  var verticalAlignment: VerticalAlignment
}

/// Nil means there is no line on that side.
struct CellBorders: Equatable {
  var left: Border?
  var top: Border?
  var right: Border?
  var bottom: Border?
}

struct Border: Equatable {
  var width: CGFloat
  var color: Color
}

/// The space between the sides of a cell and its content. The default is the one Word uses.
struct CellMargins: Equatable {
  var left: CGFloat = 5.4
  var top: CGFloat = 0
  var right: CGFloat = 5.4
  var bottom: CGFloat = 0
}

enum VerticalAlignment { case top, center, bottom }
