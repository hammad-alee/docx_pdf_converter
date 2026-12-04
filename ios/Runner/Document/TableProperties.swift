import CoreGraphics

/// The formatting a table or table style sets. Nil means it isn't set there.
struct TableProperties {
  var styleId: String?
  var alignment: TextAlignment?
  var indent: CGFloat?
  var borders = BorderProperties()
  var margins = MarginProperties()
  /// Which special parts of the table style are used.
  var look = TableLook()

  init() {}

  /// Reads a `tblPr` element.
  init(_ reader: XmlReader) {
    reader.forEachChild {
      switch reader.name {
      case "tblStyle": styleId = reader.attribute("val")
      case "jc": alignment = TextAlignment(reader.attribute("val"))
      case "tblInd": indent = reader.points("w")
      case "tblBorders": borders = BorderProperties(reader)
      case "tblCellMar": margins = MarginProperties(reader)
      case "tblLook": look = TableLook(reader)
      default: break
      }
    }
  }

  /// Fills in everything that isn't set here from `base`.
  func inheriting(_ base: TableProperties) -> TableProperties {
    var result = self
    result.alignment = alignment ?? base.alignment
    result.indent = indent ?? base.indent
    result.borders = borders.inheriting(base.borders)
    result.margins = margins.inheriting(base.margins)
    return result
  }
}

struct TableLook {
  var firstRow = false
  var firstColumn = false
  var rowBands = false

  init() {}

  /// Newer files have an attribute for each option, older ones a single number with a bit for each.
  init(_ reader: XmlReader) {
    let bits = reader.attribute("val").flatMap { Int($0, radix: 16) } ?? Self.noRowBands
    func option(_ name: String, _ bit: Int) -> Bool {
      reader.attribute(name).map(XmlReader.isOnValue) ?? (bits & bit != 0)
    }
    firstRow = option("firstRow", Self.firstRow)
    firstColumn = option("firstColumn", Self.firstColumn)
    rowBands = !option("noHBand", Self.noRowBands)
  }

  private static let firstRow = 0x0020
  private static let firstColumn = 0x0080
  private static let noRowBands = 0x0200
}

/// The formatting a cell or table style sets. Nil means it isn't set there.
struct CellProperties {
  /// How a cell takes part in a group of cells that are merged from top to bottom.
  enum Merge { case none, start, `continue` }

  var columnSpan = 1
  var merge = Merge.none
  var background: Color?
  var borders = BorderProperties()
  var margins = MarginProperties()
  var verticalAlignment: VerticalAlignment?

  init() {}

  /// Reads a `tcPr` element.
  init(_ reader: XmlReader) {
    reader.forEachChild {
      switch reader.name {
      case "gridSpan": columnSpan = max(1, reader.number("val") ?? 1)
      case "vMerge": merge = reader.attribute("val") == "restart" ? .start : .continue
      case "shd": background = reader.color("fill") ?? .transparent
      case "tcBorders": borders = BorderProperties(reader)
      case "tcMar": margins = MarginProperties(reader)
      case "vAlign":
        switch reader.attribute("val") {
        case "center": verticalAlignment = .center
        case "bottom": verticalAlignment = .bottom
        default: verticalAlignment = .top
        }
      default: break
      }
    }
  }

  /// Fills in everything that isn't set here from `base`.
  func inheriting(_ base: CellProperties) -> CellProperties {
    var result = self
    result.background = background ?? base.background
    result.borders = borders.inheriting(base.borders)
    result.margins = margins.inheriting(base.margins)
    result.verticalAlignment = verticalAlignment ?? base.verticalAlignment
    return result
  }
}

/// The lines around a table or cell, and those between its cells. A width of 0 means "no line here".
struct BorderProperties {
  var left: Border?
  var top: Border?
  var right: Border?
  var bottom: Border?
  var insideHorizontal: Border?
  var insideVertical: Border?

  init() {}

  /// Reads a `tblBorders` or `tcBorders` element.
  init(_ reader: XmlReader) {
    reader.forEachChild {
      switch reader.name {
      case "left", "start": left = Self.readBorder(reader)
      case "top": top = Self.readBorder(reader)
      case "right", "end": right = Self.readBorder(reader)
      case "bottom": bottom = Self.readBorder(reader)
      case "insideH": insideHorizontal = Self.readBorder(reader)
      case "insideV": insideVertical = Self.readBorder(reader)
      default: break
      }
    }
  }

  func inheriting(_ base: BorderProperties) -> BorderProperties {
    var result = self
    result.left = left ?? base.left
    result.top = top ?? base.top
    result.right = right ?? base.right
    result.bottom = bottom ?? base.bottom
    result.insideHorizontal = insideHorizontal ?? base.insideHorizontal
    result.insideVertical = insideVertical ?? base.insideVertical
    return result
  }

  /// Dashed, double and other special lines are drawn as normal lines.
  private static func readBorder(_ reader: XmlReader) -> Border {
    if ["nil", "none"].contains(reader.attribute("val")) { return Border(width: 0, color: .black) }
    // Border widths are in 1/8 of a point.
    let width = CGFloat(reader.number("sz") ?? 0) / 8
    return Border(width: max(thinnest, width), color: reader.color("color") ?? .black)
  }

  private static let thinnest: CGFloat = 0.25
}

struct MarginProperties {
  var left: CGFloat?
  var top: CGFloat?
  var right: CGFloat?
  var bottom: CGFloat?

  init() {}

  /// Reads a `tblCellMar` or `tcMar` element.
  init(_ reader: XmlReader) {
    reader.forEachChild {
      let width = reader.points("w").map { max(0, $0) }
      switch reader.name {
      case "left", "start": left = width
      case "top": top = width
      case "right", "end": right = width
      case "bottom": bottom = width
      default: break
      }
    }
  }

  func inheriting(_ base: MarginProperties) -> MarginProperties {
    var result = self
    result.left = left ?? base.left
    result.top = top ?? base.top
    result.right = right ?? base.right
    result.bottom = bottom ?? base.bottom
    return result
  }

  var cellMargins: CellMargins {
    let standard = CellMargins()
    return CellMargins(
      left: left ?? standard.left,
      top: top ?? standard.top,
      right: right ?? standard.right,
      bottom: bottom ?? standard.bottom
    )
  }
}
