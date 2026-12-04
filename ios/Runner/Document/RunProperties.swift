import CoreGraphics

/// The text formatting set in one place, such as a style or a run. Nil means it isn't set there.
struct RunProperties {
  var styleId: String?
  var bold: Bool?
  var italic: Bool?
  var strikethrough: Bool?
  var underline: Bool?
  var color: Color?
  var background: Color?
  var size: CGFloat?
  var font: FontReference?

  init() {}

  /// Reads an `rPr` element.
  init(_ reader: XmlReader) {
    reader.forEachChild {
      switch reader.name {
      case "rStyle": styleId = reader.attribute("val")
      case "b": bold = reader.isOn
      case "i": italic = reader.isOn
      case "strike": strikethrough = reader.isOn
      case "u": underline = reader.attribute("val") != "none"
      case "color": color = reader.color("val") ?? .black
      case "highlight":
        background = reader.attribute("val").flatMap { Self.highlightColors[$0] }.flatMap(Color.init(hex:)) ?? .transparent
      // Shading is a second way to color the background. Word draws a highlight on top of it.
      case "shd": background = background ?? reader.color("fill") ?? .transparent
      case "rFonts": font = FontReference(reader)
      // Text sizes are in half points.
      case "sz": size = reader.attribute("val").flatMap { Double($0) }.flatMap { $0 > 0 ? $0 / 2 : nil }
      default: break
      }
    }
  }

  /// Fills in everything that isn't set here from `base`.
  func inheriting(_ base: RunProperties) -> RunProperties {
    var result = self
    result.styleId = styleId ?? base.styleId
    result.bold = bold ?? base.bold
    result.italic = italic ?? base.italic
    result.strikethrough = strikethrough ?? base.strikethrough
    result.underline = underline ?? base.underline
    result.color = color ?? base.color
    result.background = background ?? base.background
    result.size = size ?? base.size
    result.font = font ?? base.font
    return result
  }

  private static let highlightColors = [
    "black": "000000", "white": "FFFFFF", "red": "FF0000", "green": "00FF00", "blue": "0000FF",
    "yellow": "FFFF00", "cyan": "00FFFF", "magenta": "FF00FF", "darkRed": "800000",
    "darkGreen": "008000", "darkBlue": "000080", "darkYellow": "808000", "darkCyan": "008080",
    "darkMagenta": "800080", "darkGray": "808080", "lightGray": "C0C0C0",
  ]
}
