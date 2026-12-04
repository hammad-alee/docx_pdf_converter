/// A font as it is written in the document: by name, or as one of the fonts of the theme.
enum FontReference {
  case name(String)
  case themeHeading
  case themeBody

  /// Reads an `rFonts` element. A font from the theme wins from a font name.
  init?(_ reader: XmlReader) {
    if let themeFont = reader.attribute("asciiTheme") {
      self = themeFont.hasPrefix("major") ? .themeHeading : .themeBody
    } else if let name = reader.attribute("ascii") {
      self = .name(name)
    } else {
      return nil
    }
  }
}

/// The fonts of the document's theme. Styles can refer to these instead of naming a font.
struct ThemeFonts {
  private var heading: String?
  private var body: String?

  init() {}

  /// Reads word/theme/theme1.xml.
  init(_ reader: XmlReader) {
    while reader.next() != .endOfDocument {
      guard reader.event == .start else { continue }
      switch reader.name {
      case "majorFont": heading = Self.readLatinFont(reader)
      case "minorFont": body = Self.readLatinFont(reader)
      default: break
      }
    }
  }

  func name(of font: FontReference?) -> String? {
    switch font {
    case .name(let name): return name
    case .themeHeading: return heading
    case .themeBody: return body
    case nil: return nil
    }
  }

  private static func readLatinFont(_ reader: XmlReader) -> String? {
    var font: String?
    reader.forEachChild { if reader.name == "latin" { font = reader.attribute("typeface") } }
    return font
  }
}
