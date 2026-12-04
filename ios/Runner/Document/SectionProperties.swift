import CoreGraphics

/// The page setup of a part of the document, and whether that part starts on a new page.
struct SectionProperties {
  private(set) var pageSetup = PageSetup()
  private(set) var startsNewPage = true

  /// Reads a `sectPr` element.
  init(_ reader: XmlReader) {
    var setup = PageSetup()
    reader.forEachChild {
      switch reader.name {
      case "pgSz":
        setup.width = reader.points("w") ?? setup.width
        setup.height = reader.points("h") ?? setup.height
      case "pgMar":
        // A negative margin means the header may overlap the text.
        setup.marginTop = reader.points("top").map(abs) ?? setup.marginTop
        setup.marginBottom = reader.points("bottom").map(abs) ?? setup.marginBottom
        // The gutter is extra space for binding the pages.
        setup.marginLeft = (reader.points("left") ?? setup.marginLeft) + (reader.points("gutter") ?? 0)
        setup.marginRight = reader.points("right") ?? setup.marginRight
      case "type":
        startsNewPage = !["continuous", "nextColumn"].contains(reader.attribute("val"))
      default: break
      }
    }
    if setup.contentWidth >= Self.minContentSize && setup.contentHeight >= Self.minContentSize { pageSetup = setup }
  }

  /// Damaged margins could leave no room for text, so at least one inch is kept.
  private static let minContentSize: CGFloat = 72
}
