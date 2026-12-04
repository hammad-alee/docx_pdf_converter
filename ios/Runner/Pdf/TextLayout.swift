import CoreText
import Foundation

/// A paragraph that has been broken into lines. All positions are measured from its top left corner.
struct TextLayout {
  struct Line {
    let text: CTLine
    let x: CGFloat
    let top: CGFloat
    let baseline: CGFloat
    let bottom: CGFloat
  }

  /// The number or bullet in front of the first line.
  struct Label {
    let text: CTLine
    let x: CGFloat
  }

  let lines: [Line]
  let label: Label?
  let imageLoader: ImageLoader

  var height: CGFloat { lines.last?.bottom ?? 0 }

  func draw(_ range: Range<Int>, in context: CGContext) {
    for index in range {
      let line = lines[index]
      if index == 0, let label { draw(label.text, x: label.x, line: line, in: context) }
      draw(line.text, x: line.x, line: line, in: context)
    }
  }

  private func draw(_ text: CTLine, x: CGFloat, line: Line, in context: CGContext) {
    let runs = (CTLineGetGlyphRuns(text) as! [CTRun]).compactMap { PositionedRun($0, lineX: x) }

    for run in runs {
      guard let background = run.style.format.background else { continue }
      context.setFillColor(background.cgColor)
      context.fill(CGRect(x: run.x, y: line.top, width: run.width, height: line.bottom - line.top))
    }

    for run in runs {
      if let picture = run.style.picture {
        draw(picture, x: run.x, baseline: line.baseline, in: context)
      } else {
        draw(run.glyphs, lineX: x, baseline: line.baseline, in: context)
      }
      let font = run.style.font
      if run.style.format.underline {
        drawStroke(above: CTFontGetUnderlinePosition(font), run, line, in: context)
      }
      if run.style.format.strikethrough {
        drawStroke(above: CTFontGetXHeight(font) / 2, run, line, in: context)
      }
    }
  }

  private func draw(_ glyphs: CTRun, lineX: CGFloat, baseline: CGFloat, in context: CGContext) {
    context.saveGState()
    // The page is measured from the top down, but letters are drawn from the bottom up.
    context.translateBy(x: lineX, y: baseline)
    context.scaleBy(x: 1, y: -1)
    context.textMatrix = .identity
    context.textPosition = .zero
    CTRunDraw(glyphs, context, CFRange(location: 0, length: 0))
    context.restoreGState()
  }

  /// Draws a line through or under text. `offset` is its distance above the baseline.
  private func drawStroke(above offset: CGFloat, _ run: PositionedRun, _ line: Line, in context: CGContext) {
    let thickness = max(CTFontGetUnderlineThickness(run.style.font), 0.5)
    context.setFillColor(run.style.format.color.cgColor)
    context.fill(CGRect(x: run.x, y: line.baseline - offset - thickness / 2, width: run.width, height: thickness))
  }

  private func draw(_ picture: RunStyle.Picture, x: CGFloat, baseline: CGFloat, in context: CGContext) {
    let target = CGRect(x: x, y: baseline - picture.size.height, width: picture.size.width, height: picture.size.height)
    guard let image = imageLoader.load(picture.image, shownSize: picture.size) else {
      // Shows that something is missing, for example a drawing in a Windows-only format.
      context.setFillColor(gray: 0.8, alpha: 1)
      context.fill(target)
      return
    }

    // The whole picture is drawn, and the parts that are cropped off fall outside the clip.
    let crop = picture.image.crop
    let wholeSize = CGSize(
      width: target.width / (1 - crop.left - crop.right), height: target.height / (1 - crop.top - crop.bottom)
    )
    context.saveGState()
    context.clip(to: target)
    context.translateBy(x: target.minX - wholeSize.width * crop.left, y: target.minY - wholeSize.height * crop.top)
    // Pictures are drawn from the bottom up as well.
    context.translateBy(x: 0, y: wholeSize.height)
    context.scaleBy(x: 1, y: -1)
    context.draw(image, in: CGRect(origin: .zero, size: wholeSize))
    context.restoreGState()
  }

  /// Text with the same formatting, and where it is on the page.
  private struct PositionedRun {
    let glyphs: CTRun
    let style: RunStyle
    let x: CGFloat
    let width: CGFloat

    init?(_ run: CTRun, lineX: CGFloat) {
      let attributes = CTRunGetAttributes(run) as NSDictionary
      guard let style = attributes[RunStyle.key.rawValue] as? RunStyle else { return nil }
      var position = CGPoint.zero
      CTRunGetPositions(run, CFRange(location: 0, length: 1), &position)
      glyphs = run
      self.style = style
      x = lineX + position.x
      width = CTRunGetTypographicBounds(run, CFRange(location: 0, length: 0), nil, nil, nil)
    }
  }
}
