import CoreGraphics

/// The paragraph formatting set in one place, such as a style. Nil means it isn't set there.
struct ParagraphProperties {
  var styleId: String?
  var alignment: TextAlignment?
  var indentLeft: CGFloat?
  var indentRight: CGFloat?
  var firstLineIndent: CGFloat?
  var spaceBefore: CGFloat?
  var spaceAfter: CGFloat?
  var lineSpacing: LineSpacing?
  var contextualSpacing: Bool?
  var keepWithNext: Bool?
  var pageBreakBefore: Bool?
  /// The list the paragraph belongs to. "0" takes it out of the list of its style.
  var listId: String?
  /// 0 for the main items of the list, 1 for the items below them and so on.
  var listLevel: Int?
  /// Formatting of the invisible mark at the end of the paragraph.
  var mark = RunProperties()
  /// Set on the last paragraph of a section.
  var section: SectionProperties?

  init() {}

  /// Reads a `pPr` element.
  init(_ reader: XmlReader) {
    reader.forEachChild {
      switch reader.name {
      case "pStyle": styleId = reader.attribute("val")
      case "jc": alignment = TextAlignment(reader.attribute("val"))
      case "ind":
        indentLeft = reader.points("left") ?? reader.points("start")
        indentRight = reader.points("right") ?? reader.points("end")
        firstLineIndent = reader.points("hanging").map { -$0 } ?? reader.points("firstLine")
      case "spacing":
        spaceBefore = Self.readSpace(reader, "before")
        spaceAfter = Self.readSpace(reader, "after")
        lineSpacing = Self.readLineSpacing(reader)
      case "contextualSpacing": contextualSpacing = reader.isOn
      case "keepNext": keepWithNext = reader.isOn
      case "pageBreakBefore": pageBreakBefore = reader.isOn
      case "numPr":
        reader.forEachChild {
          switch reader.name {
          case "numId": listId = reader.attribute("val")
          case "ilvl": listLevel = reader.number("val")
          default: break
          }
        }
      case "rPr": mark = RunProperties(reader)
      case "sectPr": section = SectionProperties(reader)
      default: break
      }
    }
  }

  /// Fills in everything that isn't set here from `base`.
  func inheriting(_ base: ParagraphProperties) -> ParagraphProperties {
    var result = self
    result.alignment = alignment ?? base.alignment
    result.indentLeft = indentLeft ?? base.indentLeft
    result.indentRight = indentRight ?? base.indentRight
    result.firstLineIndent = firstLineIndent ?? base.firstLineIndent
    result.spaceBefore = spaceBefore ?? base.spaceBefore
    result.spaceAfter = spaceAfter ?? base.spaceAfter
    result.lineSpacing = lineSpacing ?? base.lineSpacing
    result.contextualSpacing = contextualSpacing ?? base.contextualSpacing
    result.keepWithNext = keepWithNext ?? base.keepWithNext
    result.pageBreakBefore = pageBreakBefore ?? base.pageBreakBefore
    result.listId = listId ?? base.listId
    result.listLevel = listLevel ?? base.listLevel
    return result
  }

  var format: ParagraphFormat {
    ParagraphFormat(
      alignment: alignment ?? .start,
      indentLeft: indentLeft ?? 0,
      indentRight: indentRight ?? 0,
      firstLineIndent: firstLineIndent ?? 0,
      spaceBefore: spaceBefore ?? 0,
      spaceAfter: spaceAfter ?? 0,
      lineSpacing: lineSpacing ?? .multiple(1),
      keepWithNext: keepWithNext ?? false
    )
  }

  /// The space Word uses for "automatic" spacing, which comes from web pages.
  private static let automaticSpace: CGFloat = 14

  /// What the line spacing of a normal line is measured in: 240 twips.
  private static let singleLine: CGFloat = 12

  private static func readSpace(_ reader: XmlReader, _ side: String) -> CGFloat? {
    if let automatic = reader.attribute("\(side)Autospacing"), XmlReader.isOnValue(automatic) { return automaticSpace }
    return reader.points(side).map { max(0, $0) }
  }

  private static func readLineSpacing(_ reader: XmlReader) -> LineSpacing? {
    guard let line = reader.points("line"), line > 0 else { return nil }
    switch reader.attribute("lineRule") {
    case "exact": return .exactly(line)
    case "atLeast": return .atLeast(line)
    default: return .multiple(line / singleLine)
    }
  }
}
