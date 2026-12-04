import CoreText
import Foundation

/// What is needed to draw a piece of text that Core Text doesn't draw or measure by itself.
/// It is attached to the text as an attribute.
final class RunStyle {
  static let key = NSAttributedString.Key("RunStyle")

  let format: TextFormat
  let font: CTFont
  let picture: Picture?

  struct Picture {
    let image: DocxImage
    let size: CGSize
  }

  init(format: TextFormat, font: CTFont, picture: Picture? = nil) {
    self.format = format
    self.font = font
    self.picture = picture
  }

  var attributes: [NSAttributedString.Key: Any] {
    var attributes: [NSAttributedString.Key: Any] = [
      Self.key: self,
      NSAttributedString.Key(kCTFontAttributeName as String): font,
      NSAttributedString.Key(kCTForegroundColorAttributeName as String): format.color.cgColor,
      // Draws "ffi" as three letters instead of one joined symbol, so searching the PDF for "office" works.
      NSAttributedString.Key(kCTLigatureAttributeName as String): 0,
    ]
    if let picture {
      attributes[NSAttributedString.Key(kCTRunDelegateAttributeName as String)] = Self.reserveWidth(picture.size.width)
    }
    return attributes
  }

  /// Makes Core Text leave room for a picture.
  private static func reserveWidth(_ width: CGFloat) -> CTRunDelegate? {
    var callbacks = CTRunDelegateCallbacks(
      version: kCTRunDelegateVersion1,
      dealloc: { Unmanaged<NSNumber>.fromOpaque($0).release() },
      getAscent: { _ in 0 },
      getDescent: { _ in 0 },
      getWidth: { CGFloat(Unmanaged<NSNumber>.fromOpaque($0).takeUnretainedValue().doubleValue) }
    )
    return CTRunDelegateCreate(&callbacks, Unmanaged.passRetained(NSNumber(value: Double(width))).toOpaque())
  }
}

extension Color {
  var cgColor: CGColor {
    CGColor(srgbRed: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1)
  }
}
