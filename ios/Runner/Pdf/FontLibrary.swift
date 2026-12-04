import CoreText
import Foundation

/// Finds a font for text.
///
/// A .docx names its fonts but doesn't contain them. iOS has some of them, such as Arial. Microsoft's own fonts
/// may not be shipped with an app, so free fonts with letters of the same width replace Calibri and Cambria.
final class FontLibrary {
  private var fonts: [String: CTFont] = [:]

  func font(for format: TextFormat) -> CTFont {
    let key = "\(format.font) \(format.size) \(format.bold) \(format.italic)"
    if let font = fonts[key] { return font }
    let font = bundledFont(for: format) ?? systemFont(for: format)
    fonts[key] = font
    return font
  }

  private func bundledFont(for format: TextFormat) -> CTFont? {
    guard let family = Self.bundledFamilies[format.font.lowercased()] else { return nil }
    let style = format.bold ? (format.italic ? "BoldItalic" : "Bold") : (format.italic ? "Italic" : "Regular")
    guard let url = Bundle.main.url(forResource: "\(family)-\(style)", withExtension: "ttf"),
      let font = CGDataProvider(url: url as CFURL).flatMap(CGFont.init)
    else { return nil }
    return CTFontCreateWithGraphicsFont(font, format.size, nil, nil)
  }

  private func systemFont(for format: TextFormat) -> CTFont {
    let name = Self.similarFamilies[format.font.lowercased()] ?? format.font
    var font = CTFontCreateWithName(name as CFString, format.size, nil)
    // iOS silently chooses another font if it doesn't have the one that was asked for.
    if (CTFontCopyFamilyName(font) as String).lowercased() != name.lowercased() {
      font = CTFontCreateWithName(Self.defaultFamily as CFString, format.size, nil)
    }

    var traits = CTFontSymbolicTraits()
    if format.bold { traits.insert(.traitBold) }
    if format.italic { traits.insert(.traitItalic) }
    return CTFontCreateCopyWithSymbolicTraits(font, format.size, nil, traits, [.traitBold, .traitItalic]) ?? font
  }

  private static let defaultFamily = "Helvetica"

  private static let bundledFamilies = [
    "calibri": "Carlito",
    "calibri light": "Carlito",
    "cambria": "Caladea",
  ]

  private static let similarFamilies = [
    "times": "Times New Roman",
    "garamond": "Times New Roman",
    "book antiqua": "Palatino",
    "palatino linotype": "Palatino",
    "century": "Times New Roman",
    "consolas": "Courier New",
    "lucida console": "Courier New",
    "courier": "Courier New",
  ]
}
