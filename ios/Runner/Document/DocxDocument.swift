import CoreGraphics

// Sizes and distances are in points, the unit of iOS and PDF.

/// The content of a Word document. `pageCount` is nil if the file doesn't say where its pages break.
struct DocxDocument {
  let blocks: [DocxBlock]
  let pageCount: Int?
  let pageSetup: PageSetup

  /// All paragraphs in reading order, including those in tables.
  var paragraphs: [DocxParagraph] { blocks.flatMap(\.paragraphs) }
}

/// A part of the document that takes up the full width.
enum DocxBlock {
  case paragraph(DocxParagraph)
  case table(DocxTable)

  var paragraphs: [DocxParagraph] {
    switch self {
    case .paragraph(let paragraph): return [paragraph]
    case .table(let table): return table.rows.flatMap(\.cells).flatMap(\.blocks).flatMap(\.paragraphs)
    }
  }

  /// True if the author chose to start a new page here, rather than the previous page being full.
  var pageBreakBefore: Bool {
    get {
      switch self {
      case .paragraph(let paragraph): return paragraph.pageBreakBefore
      case .table(let table): return table.pageBreakBefore
      }
    }
    set {
      switch self {
      case .paragraph(var paragraph):
        paragraph.pageBreakBefore = newValue
        self = .paragraph(paragraph)
      case .table(var table):
        table.pageBreakBefore = newValue
        self = .table(table)
      }
    }
  }
}

/// The size and margins of the pages. The default is A4 with margins of one inch.
struct PageSetup: Equatable {
  var width: CGFloat = 595.3
  var height: CGFloat = 841.9
  var marginTop: CGFloat = 72
  var marginBottom: CGFloat = 72
  var marginLeft: CGFloat = 72
  var marginRight: CGFloat = 72

  var contentWidth: CGFloat { width - marginLeft - marginRight }
  var contentHeight: CGFloat { height - marginTop - marginBottom }
}

struct DocxParagraph {
  var runs: [DocxRun]
  /// 1 to 9 for headings and nil for normal text.
  var headingLevel: Int?
  /// The page the paragraph starts on in Word.
  var page: Int
  var pageBreakBefore: Bool
  var format: ParagraphFormat
  /// The number or bullet of a list item.
  var label: ListLabel?
  /// Decides the height of a paragraph without text.
  var emptyLineFormat: TextFormat

  var text: String { runs.map(\.text).joined() }
}

/// A piece of text with the same formatting throughout, or an image between the text.
struct DocxRun {
  var text: String
  var format = TextFormat()
  var image: DocxImage?
}

/// The number or bullet in front of a list item. `alignment` says which side of it is at the first line indent.
struct ListLabel: Equatable {
  var text: String
  var format = TextFormat()
  var alignment = TextAlignment.start
  var separator = LabelSeparator.tab
}

/// What comes between the label and the text of a list item.
enum LabelSeparator { case tab, space, nothing }

/// A picture stored in the .docx under the name `part`, and the size it is shown at.
struct DocxImage: Equatable {
  var part: String
  var width: CGFloat
  var height: CGFloat
  var crop = Crop()
}

/// How much of each side of a picture is cut off, from 0 to 1.
struct Crop: Equatable {
  var left: CGFloat = 0
  var top: CGFloat = 0
  var right: CGFloat = 0
  var bottom: CGFloat = 0
}

struct TextFormat: Equatable {
  var bold = false
  var italic = false
  var underline = false
  var strikethrough = false
  var color = Color.black
  /// The highlight color, or nil if there is none.
  var background: Color?
  /// Word uses 10 points and Times New Roman if a document doesn't set these.
  var size: CGFloat = 10
  var font = "Times New Roman"
}

struct ParagraphFormat: Equatable {
  var alignment = TextAlignment.start
  var indentLeft: CGFloat = 0
  var indentRight: CGFloat = 0
  /// Added to `indentLeft` for the first line. It is negative for a hanging indent.
  var firstLineIndent: CGFloat = 0
  var spaceBefore: CGFloat = 0
  var spaceAfter: CGFloat = 0
  var lineSpacing = LineSpacing.multiple(1)
  var keepWithNext = false
}

enum TextAlignment {
  case start, center, end, justified

  /// Reads the value of a `jc` element.
  init(_ value: String?) {
    switch value {
    case "center": self = .center
    case "right", "end": self = .end
    case "both", "distribute": self = .justified
    default: self = .start
    }
  }
}

enum LineSpacing: Equatable {
  /// A multiple of the normal height of the line.
  case multiple(CGFloat)
  case exactly(CGFloat)
  case atLeast(CGFloat)
}

struct Color: Equatable {
  let red: UInt8
  let green: UInt8
  let blue: UInt8
  var isTransparent = false

  static let black = Color(red: 0, green: 0, blue: 0)

  /// Says explicitly that there is no background color, where nil means that it isn't set.
  static let transparent = Color(red: 0, green: 0, blue: 0, isTransparent: true)
}

extension Color {
  init?(hex: String) {
    guard hex.count == 6, let value = UInt32(hex, radix: 16) else { return nil }
    self.init(red: UInt8(value >> 16), green: UInt8(value >> 8 & 0xFF), blue: UInt8(value & 0xFF))
  }
}
