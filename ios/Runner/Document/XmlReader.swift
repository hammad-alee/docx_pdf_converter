import CoreGraphics
import Foundation
import libxml2

/// Reads XML from start to end, one tag at a time, so that large documents stay cheap to read.
///
/// This wraps the reader of libxml2, which is part of iOS. Names are given without their namespace,
/// because the namespaces differ between docx variants.
final class XmlReader {
  enum Event { case start, end, text, endOfDocument }

  private(set) var event = Event.text
  private(set) var name = ""

  /// True if the XML is damaged. The reader then acts as if the document ends there.
  private(set) var hasFailed = false

  private var depth = 0
  private var isEmptyElement = false
  private let reader: xmlTextReaderPtr?
  private let data: NSData

  init(_ data: Data) {
    self.data = data as NSData // Kept, because the reader doesn't copy it.
    reader = xmlReaderForMemory(
      self.data.bytes.assumingMemoryBound(to: CChar.self), Int32(self.data.length), nil, nil,
      Int32(XML_PARSE_NONET.rawValue | XML_PARSE_NOERROR.rawValue | XML_PARSE_NOWARNING.rawValue)
    )
  }

  deinit {
    xmlFreeTextReader(reader)
  }

  /// Moves to the next tag or text.
  @discardableResult
  func next() -> Event {
    if event == .end { depth -= 1 }
    // `<w:b/>` is a single tag for libxml2, but it is easier to handle if it ends like any other element.
    if event == .start && isEmptyElement {
      event = .end
      return event
    }

    while true {
      let result = xmlTextReaderRead(reader)
      guard result == 1 else {
        hasFailed = result != 0
        event = .endOfDocument
        return event
      }
      switch xmlTextReaderNodeType(reader) {
      case Int32(XML_READER_TYPE_ELEMENT.rawValue):
        event = .start
        depth += 1
        isEmptyElement = xmlTextReaderIsEmptyElement(reader) == 1
      case Int32(XML_READER_TYPE_END_ELEMENT.rawValue):
        event = .end
      case Int32(XML_READER_TYPE_TEXT.rawValue), Int32(XML_READER_TYPE_CDATA.rawValue),
        Int32(XML_READER_TYPE_WHITESPACE.rawValue), Int32(XML_READER_TYPE_SIGNIFICANT_WHITESPACE.rawValue):
        event = .text
        return event
      default:
        continue // Comments and the like.
      }
      name = String(cString: xmlTextReaderConstLocalName(reader))
      return event
    }
  }

  /// Moves to the first element of the document.
  func moveToRoot() {
    while next() != .start && event != .endOfDocument {}
  }

  /// Runs `action` on the start tag of each direct child of the current element.
  /// Whatever `action` doesn't read of a child is skipped.
  func forEachChild(_ action: () -> Void) {
    let parentDepth = depth
    while next() != .endOfDocument {
      if event == .end && depth == parentDepth { return }
      guard event == .start else { continue }
      action()
      if event == .start { skipElement() }
    }
  }

  func skipElement() {
    let startDepth = depth
    while next() != .endOfDocument {
      if event == .end && depth == startDepth { return }
    }
  }

  /// Returns the text of the current element and moves to its end.
  func readText() -> String {
    var text = ""
    let startDepth = depth
    while next() != .endOfDocument {
      if event == .end && depth == startDepth { break }
      if event == .text { text += String(cString: xmlTextReaderConstValue(reader)) }
    }
    return text
  }

  func attribute(_ name: String) -> String? {
    defer { xmlTextReaderMoveToElement(reader) }
    while xmlTextReaderMoveToNextAttribute(reader) == 1 {
      if String(cString: xmlTextReaderConstLocalName(reader)) == name {
        return String(cString: xmlTextReaderConstValue(reader))
      }
    }
    return nil
  }
}

/// How Word writes its values.
extension XmlReader {
  /// Reads an on/off setting such as `<w:b/>` or `<w:b w:val="0"/>`. Without a value it means on.
  var isOn: Bool { attribute("val").map(Self.isOnValue) ?? true }

  static func isOnValue(_ value: String) -> Bool { !["0", "false", "off"].contains(value) }

  func number(_ name: String) -> Int? { attribute(name).flatMap { Int($0) } }

  /// Reads a distance in points. Word stores these in twips, which are 1/20 of a point.
  func points(_ name: String) -> CGFloat? {
    guard let twips = attribute(name).flatMap({ Double($0) }), twips.isFinite else { return nil }
    return twips / 20
  }

  /// Reads a color such as "FF0000". Returns nil for "auto", which leaves the choice to Word.
  func color(_ name: String) -> Color? { attribute(name).flatMap(Color.init(hex:)) }
}
