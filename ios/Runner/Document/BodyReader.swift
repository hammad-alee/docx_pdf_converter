/// Reads the main text of a document, word/document.xml.
final class BodyReader {
  private(set) var blocks: [DocxBlock] = []

  /// The page setup of the last section. One size is used for all pages.
  private(set) var pageSetup = PageSetup()

  private let reader: XmlReader
  private let styles: DocxStyles
  private let numbering: ListNumbering
  private let pages: PageCounter
  private let pictureReader: PictureReader

  // Stacks, because a text box puts paragraphs inside another paragraph, and a cell can contain a table.
  private var openParagraphs: [ParagraphBuilder] = []
  private var openTables: [TableBuilder] = []

  /// The paragraph directly before the next one, or nil if something else is in between.
  private var previousParagraph: ParagraphBuilder?
  private var pageBreakPending = false
  private var sectionStart = 0

  init(
    _ reader: XmlReader, styles: DocxStyles, numbering: ListNumbering, pages: PageCounter, imageParts: [String: String]
  ) {
    self.reader = reader
    self.styles = styles
    self.numbering = numbering
    self.pages = pages
    pictureReader = PictureReader(reader: reader, imageParts: imageParts)
  }

  private var currentCell: TableBuilder.Cell? { openTables.last?.currentCell }

  func read() throws {
    reader.moveToRoot()
    guard reader.name == "document" else { throw DocxError.invalidDocument }

    while reader.next() != .endOfDocument {
      switch reader.event {
      case .start:
        onTextStart(openParagraphs.last)
        if reader.event == .start, let table = openTables.last { onTableStart(table) }
      case .end: onEnd()
      default: break
      }
    }
  }

  private func onTextStart(_ current: ParagraphBuilder?) {
    switch reader.name {
    case "p":
      openParagraphs.append(
        ParagraphBuilder(styles: styles, numbering: numbering, pages: pages, tableStyle: currentCell?.style)
      )
    case "pPr":
      let properties = ParagraphProperties(reader)
      current?.properties = properties
    case "r": current?.runProperties = RunProperties()
    case "rPr":
      let properties = RunProperties(reader)
      current?.runProperties = properties
    case "t":
      let text = reader.readText()
      current?.append(text)
    case "tab": current?.append("\t")
    case "br", "cr":
      switch reader.attribute("type") {
      case nil, "textWrapping": current?.append("\n")
      case "page": if let current { onPageBreak(current) }
      default: break
      }
    case "noBreakHyphen": current?.append(Self.nonBreakingHyphen)
    case "pic": if let image = pictureReader.read() { current?.append(image) }
    case "lastRenderedPageBreak": pages.onPageBreak()
    case "sectPr": onSectionEnd(SectionProperties(reader))
    case "tbl":
      openTables.append(TableBuilder(styles: styles, pageBreakBefore: pageBreakPending && openTables.isEmpty))
      pageBreakPending = false
    default: if Self.skippedElements.contains(reader.name) { reader.skipElement() }
    }
  }

  private func onTableStart(_ table: TableBuilder) {
    switch reader.name {
    case "tblPr": table.properties = TableProperties(reader)
    case "tblGrid":
      reader.forEachChild { if reader.name == "gridCol" { table.columnWidths.append(reader.points("w") ?? 0) } }
    case "tr":
      pages.onRowStart()
      table.startRow()
    case "gridBefore": table.currentRow?.skippedColumns = max(0, reader.number("val") ?? 0)
    case "trHeight": table.currentRow?.minHeight = max(0, reader.points("val") ?? 0)
    case "tblHeader": table.currentRow?.isHeader = reader.isOn
    case "tc":
      pages.onCellStart()
      table.startCell()
      previousParagraph = nil
    case "tcPr":
      let properties = CellProperties(reader)
      table.currentCell?.properties = properties
    default: break
    }
  }

  private func onEnd() {
    switch reader.name {
    case "p": onParagraphEnd(openParagraphs.removeLast())
    case "tr": pages.onRowEnd()
    case "tbl":
      let table = openTables.removeLast().build()
      updateCurrentBlocks { $0.append(.table(table)) }
      previousParagraph = nil
    default: break
    }
  }

  private func onPageBreak(_ paragraph: ParagraphBuilder) {
    guard openTables.isEmpty else { return } // Word ignores page breaks inside a table.
    // The text after the break becomes a paragraph of its own.
    if paragraph.hasContent { addParagraph(paragraph) }
    paragraph.continueAfterPageBreak()
    pageBreakPending = true
  }

  private func onParagraphEnd(_ paragraph: ParagraphBuilder) {
    // Nothing after a page break means the break belongs to the next paragraph.
    if paragraph.hasContent || !paragraph.followsPageBreak { addParagraph(paragraph) }
    if let section = paragraph.properties.section { onSectionEnd(section) }
  }

  private func addParagraph(_ builder: ParagraphBuilder) {
    var paragraph = builder.build(followsPendingBreak: pageBreakPending)
    pageBreakPending = false

    updateCurrentBlocks { blocks in
      // "Don't add space between paragraphs of the same style", which Word uses for lists.
      if case .paragraph(var last)? = blocks.last, let previous = previousParagraph,
        previous.properties.styleId == builder.properties.styleId {
        if previous.hasContextualSpacing {
          last.format.spaceAfter = 0
          blocks[blocks.count - 1] = .paragraph(last)
        }
        if builder.hasContextualSpacing { paragraph.format.spaceBefore = 0 }
      }
      blocks.append(.paragraph(paragraph))
    }
    previousParagraph = builder
  }

  /// New blocks belong to the table cell that is being read, or to the document itself.
  private func updateCurrentBlocks(_ update: (inout [DocxBlock]) -> Void) {
    if let cell = currentCell { update(&cell.blocks) } else { update(&blocks) }
  }

  /// A section's properties come after its content, so its first block is updated afterwards.
  private func onSectionEnd(_ section: SectionProperties) {
    pageSetup = section.pageSetup
    if section.startsNewPage && sectionStart > 0 && sectionStart < blocks.count {
      blocks[sectionStart].pageBreakBefore = true
    }
    sectionStart = blocks.count
  }

  private static let nonBreakingHyphen = "\u{2011}"

  private static let skippedElements: Set = [
    "moveFrom", // The old copy of text that was moved.
    "Fallback", // A second copy of a text box, for old Word versions.
    "tblPrEx", // Formatting of a table that another table was merged into.
  ]
}
