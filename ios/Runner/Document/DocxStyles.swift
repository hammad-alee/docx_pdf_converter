/// The named styles of a document, such as "Heading 1" or "Strong".
final class DocxStyles {
  struct Style {
    var basedOn: String?
    var headingLevel: Int?
    var paragraph = ParagraphProperties()
    var run = RunProperties()
    var table = TableProperties()
    var cell = CellProperties()
    /// Extra formatting for parts of a table, such as "firstRow".
    var tableParts: [String: Style] = [:]

    func inheriting(_ base: Style) -> Style {
      var result = self
      result.headingLevel = headingLevel ?? base.headingLevel
      result.paragraph = paragraph.inheriting(base.paragraph)
      result.run = run.inheriting(base.run)
      result.table = table.inheriting(base.table)
      result.cell = cell.inheriting(base.cell)
      result.tableParts = tableParts.merging(base.tableParts) { part, basePart in part.inheriting(basePart) }
      return result
    }
  }

  private let themeFonts: ThemeFonts
  private var styles: [String: Style] = [:]
  private var defaultParagraphStyleId: String?
  private var defaultTableStyleId: String?
  private var defaults = Style()
  private var resolvedStyles: [String: Style] = [:]

  /// Used for documents without styles.
  init() {
    themeFonts = ThemeFonts()
  }

  /// Reads word/styles.xml.
  init(_ reader: XmlReader, numbering: ListNumbering, themeFonts: ThemeFonts) {
    self.themeFonts = themeFonts
    reader.moveToRoot()
    reader.forEachChild {
      switch reader.name {
      case "docDefaults":
        reader.forEachChild { Self.readStyle(reader, into: &defaults) }
      case "style":
        let id = reader.attribute("styleId") ?? ""
        if let isDefault = reader.attribute("default"), XmlReader.isOnValue(isDefault) {
          switch reader.attribute("type") {
          case "paragraph": defaultParagraphStyleId = id
          case "table": defaultTableStyleId = id
          default: break
          }
        }
        var style = Style()
        Self.readStyle(reader, into: &style)
        style.paragraph = numbering.addListIndents(to: style.paragraph)
        styles[id] = style
      default: break
      }
    }
  }

  /// The complete formatting of a paragraph style, including the document's defaults.
  /// In a table, what the paragraph style doesn't set comes from the `tableStyle`.
  func paragraphStyle(_ id: String?, tableStyle: Style?) -> Style {
    var style = resolve(existing(id) ?? defaultParagraphStyleId)
    if let tableStyle { style = style.inheriting(tableStyle) }
    return style.inheriting(defaults)
  }

  /// The formatting a character style adds to that of its paragraph.
  func characterStyle(_ id: String?) -> Style { resolve(id) }

  func tableStyle(_ id: String?) -> Style { resolve(existing(id) ?? defaultTableStyleId) }

  func fontName(_ font: FontReference?) -> String? { themeFonts.name(of: font) }

  private func existing(_ id: String?) -> String? { id.flatMap { styles[$0] == nil ? nil : $0 } }

  /// A style inherits everything it doesn't set from the style it is based on.
  private func resolve(_ id: String?) -> Style {
    guard let id else { return Style() }
    if let resolved = resolvedStyles[id] { return resolved }

    var result = Style()
    var current = styles[id]
    var steps = 0
    // The limit is for damaged styles that are based on each other.
    while let style = current, steps < styles.count {
      result = result.inheriting(style)
      current = style.basedOn.flatMap { styles[$0] }
      steps += 1
    }
    resolvedStyles[id] = result
    return result
  }

  private static func readStyle(_ reader: XmlReader, into style: inout Style) {
    reader.forEachChild {
      switch reader.name {
      case "name": style.headingLevel = readHeadingLevel(reader)
      case "basedOn": style.basedOn = reader.attribute("val")
      case "pPr": style.paragraph = ParagraphProperties(reader)
      case "rPr": style.run = RunProperties(reader)
      case "tblPr": style.table = TableProperties(reader)
      case "tcPr": style.cell = CellProperties(reader)
      case "tblStylePr":
        var part = Style()
        let type = reader.attribute("type") ?? ""
        readStyle(reader, into: &part)
        style.tableParts[type] = part
      default: break
      }
    }
  }

  /// Style ids are translated ("berschrift1" in German documents), but the names of built-in
  /// styles are always stored in English.
  private static func readHeadingLevel(_ reader: XmlReader) -> Int? {
    let name = (reader.attribute("val") ?? "").lowercased()
    guard name.hasPrefix("heading "), let level = Int(name.dropFirst("heading ".count)) else { return nil }
    return (1...9).contains(level) ? level : nil
  }
}
