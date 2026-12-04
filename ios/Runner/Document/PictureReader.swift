import CoreGraphics

/// Reads pictures.
struct PictureReader {
  let reader: XmlReader
  /// The file in the .docx for each relationship id.
  let imageParts: [String: String]

  /// Reads a `pic` element. Returns nil if the picture isn't stored in the document.
  func read() -> DocxImage? {
    var part: String?
    var crop = Crop()
    var size = CGSize.zero
    reader.forEachChild {
      switch reader.name {
      case "blipFill":
        reader.forEachChild {
          switch reader.name {
          case "blip": part = reader.attribute("embed").flatMap { imageParts[$0] }
          case "srcRect": crop = Crop(left: fraction("l"), top: fraction("t"), right: fraction("r"), bottom: fraction("b"))
          default: break
          }
        }
      case "spPr":
        reader.forEachChild {
          guard reader.name == "xfrm" else { return }
          reader.forEachChild {
            if reader.name == "ext" { size = CGSize(width: emuToPoints("cx"), height: emuToPoints("cy")) }
          }
        }
      default: break
      }
    }
    guard let part, size.width > 0, size.height > 0 else { return nil }
    // Damaged values could cut off everything.
    let isUsable = crop.left + crop.right < 1 && crop.top + crop.bottom < 1
    return DocxImage(part: part, width: size.width, height: size.height, crop: isUsable ? crop : Crop())
  }

  /// Word stores these in thousandths of a percent.
  private func fraction(_ name: String) -> CGFloat {
    min(max(CGFloat(reader.number(name) ?? 0) / 100_000, 0), 1)
  }

  /// Pictures are measured in EMU, of which there are 12,700 in a point.
  private func emuToPoints(_ name: String) -> CGFloat { CGFloat(reader.number(name) ?? 0) / 12_700 }
}
