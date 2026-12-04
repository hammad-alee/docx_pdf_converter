import Foundation
import ImageIO

/// Loads the pictures of a .docx file, no larger than the PDF needs them.
final class ImageLoader {
  private let zip: ZipArchive

  /// The PDF stores a picture only once if it is drawn again as the same object.
  private let images = NSCache<NSString, CGImage>()

  init(docx: URL) throws {
    zip = try ZipArchive(url: docx)
    images.totalCostLimit = Self.maxCachedBytes
  }

  /// Returns the whole picture, also if it is cropped, or nil if iOS can't read this kind of file.
  func load(_ image: DocxImage, shownSize: CGSize) -> CGImage? {
    let wholeWidth = shownSize.width / (1 - image.crop.left - image.crop.right)
    let wholeHeight = shownSize.height / (1 - image.crop.top - image.crop.bottom)
    let longestSide = Int((max(wholeWidth, wholeHeight) * Self.pixelsPerPoint).rounded(.up))

    let key = "\(image.part) \(longestSide)" as NSString
    if let cached = images.object(forKey: key) { return cached }
    guard let loaded = decode(image.part, longestSide: longestSide) else { return nil }
    images.setObject(loaded, forKey: key, cost: loaded.bytesPerRow * loaded.height)
    return loaded
  }

  private func decode(_ part: String, longestSide: Int) -> CGImage? {
    guard let data = try? zip.read(part), let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceThumbnailMaxPixelSize: longestSide, // Smaller pictures keep their own size.
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
  }

  private static let maxCachedBytes = 50_000_000

  /// 150 pixels per inch, which is sharp enough for reading and normal printing.
  private static let pixelsPerPoint: CGFloat = 150 / 72
}
