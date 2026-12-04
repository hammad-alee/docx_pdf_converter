import CoreGraphics

/// An area that is filled from top to bottom.
protocol PageArea: AnyObject {
  /// How much room there is in an empty area.
  var contentHeight: CGFloat { get }
  var usedHeight: CGFloat { get }

  func startNewPage()
  func addSpace(_ height: CGFloat)

  /// Runs `action` with a context whose origin is the top left corner of the area.
  func draw(_ action: @escaping (CGContext) -> Void)
}

extension PageArea {
  /// Adding up fractions gives tiny errors, which shouldn't move a line to the next page.
  func hasRoom(for height: CGFloat) -> Bool { usedHeight + height <= contentHeight + 0.01 }
}

/// An endless area that remembers what is drawn in it. It is used for a table inside a table cell,
/// whose height has to be known before drawing it.
final class RecordedArea: PageArea {
  let contentHeight = CGFloat.greatestFiniteMagnitude
  private(set) var usedHeight: CGFloat = 0
  private var actions: [(CGContext) -> Void] = []

  func startNewPage() {}

  func addSpace(_ height: CGFloat) {
    usedHeight += height
  }

  func draw(_ action: @escaping (CGContext) -> Void) {
    actions.append(action)
  }

  func replay(in context: CGContext) {
    actions.forEach { $0(context) }
  }
}
