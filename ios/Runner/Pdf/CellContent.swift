import CoreGraphics

/// The paragraphs and tables in a table cell, laid out below each other.
final class CellContent {
  private let width: CGFloat
  private let paragraphLayout: ParagraphLayout
  private var items: [Item] = []
  private(set) var height: CGFloat = 0

  /// A paragraph or table. `breaks` are the places below which a new page can start, measured from `top`.
  private struct Item {
    let top: CGFloat
    let breaks: [CGFloat]
    /// Draws the part between two heights, also measured from `top`.
    let draw: (CGContext, ClosedRange<CGFloat>) -> Void

    var bottom: CGFloat { top + (breaks.last ?? 0) }
  }

  init(_ blocks: [DocxBlock], width: CGFloat, paragraphLayout: ParagraphLayout) {
    self.width = width
    self.paragraphLayout = paragraphLayout
    for block in blocks {
      switch block {
      case .paragraph(let paragraph): add(paragraph)
      case .table(let table): add(table)
      }
    }
  }

  private func add(_ paragraph: DocxParagraph) {
    let layout = paragraphLayout.create(paragraph, availableWidth: width)
    height += paragraph.format.spaceBefore
    items.append(
      Item(top: height, breaks: layout.lines.map(\.bottom)) { context, part in
        let visible = layout.lines.indices.filter { part.contains((layout.lines[$0].top + layout.lines[$0].bottom) / 2) }
        if let first = visible.first, let last = visible.last { layout.draw(first..<last + 1, in: context) }
      }
    )
    height += layout.height + paragraph.format.spaceAfter
  }

  private func add(_ table: DocxTable) {
    let area = RecordedArea()
    var rowBottoms: [CGFloat] = []
    TableWriter(table, area: area, availableWidth: width, paragraphLayout: paragraphLayout)
      .draw { rowBottoms.append(area.usedHeight) }
    items.append(
      Item(top: height, breaks: rowBottoms) { context, part in
        // Borders lie half outside the table, so a table that isn't split isn't clipped.
        if part.lowerBound > 0 || part.upperBound < area.usedHeight {
          context.clip(to: CGRect(x: -1, y: part.lowerBound, width: 10_000, height: part.upperBound - part.lowerBound))
        }
        area.replay(in: context)
      }
    )
    height += area.usedHeight
  }

  /// Finds how far the content can be drawn if it starts at `start` and `room` is available, without
  /// cutting through a line of text. With `force`, at least one line is included even if it doesn't fit.
  func findBreak(from start: CGFloat, room: CGFloat, force: Bool) -> CGFloat {
    if height - start <= room { return height }
    let breaks = items.flatMap { item in item.breaks.map { item.top + $0 } }.filter { $0 > start }
    return breaks.last { $0 - start <= room } ?? (force ? breaks.first ?? height : start)
  }

  /// Draws the content between two heights, with `start` at the top of the context.
  func draw(in context: CGContext, from start: CGFloat, to end: CGFloat) {
    for item in items where item.top < end && item.bottom > start {
      context.saveGState()
      context.translateBy(x: 0, y: item.top - start)
      item.draw(context, (start - item.top)...(end - item.top))
      context.restoreGState()
    }
  }
}
