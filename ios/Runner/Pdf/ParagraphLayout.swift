import CoreText
import Foundation

/// Breaks paragraphs into lines.
struct ParagraphLayout {
  /// Pictures are made to fit a page with this much room.
  let pageHeight: CGFloat
  let imageLoader: ImageLoader
  let fonts: FontLibrary

  /// Lays out a paragraph in an area of `availableWidth`, such as a page or a table cell.
  func create(_ paragraph: DocxParagraph, availableWidth: CGFloat) -> TextLayout {
    let format = paragraph.format
    let width = min(max(availableWidth - format.indentRight, min(Self.minWidth, availableWidth)), availableWidth)
    let maxIndent = max(0, width - Self.minWidth)
    let left = min(max(format.indentLeft, 0), maxIndent)
    var firstLine = min(max(left + format.firstLineIndent, 0), maxIndent)

    let text = createText(paragraph, maxPictureWidth: max(width - left, Self.minWidth))
    var label: TextLayout.Label?
    if let listLabel = paragraph.label {
      let placed = place(listLabel, at: firstLine, indent: left)
      // The label of a centered item has to move along with its text, so it can't be in the margin.
      if format.alignment != .center && format.alignment != .end && placed.textStart <= maxIndent {
        label = placed.label
        firstLine = placed.textStart
      } else {
        text.insert(attributed("\(listLabel.text) ", listLabel.format), at: 0)
      }
    }
    addTabStops(to: text)

    let lines = breakIntoLines(text, format: format, width: width, firstLineStart: firstLine, otherLinesStart: left)
    return TextLayout(lines: lines, label: label, imageLoader: imageLoader)
  }

  private func createText(_ paragraph: DocxParagraph, maxPictureWidth: CGFloat) -> NSMutableAttributedString {
    let text = NSMutableAttributedString()
    for run in paragraph.runs {
      if let image = run.image {
        let scale = min(1, maxPictureWidth / image.width, pageHeight / image.height)
        let size = CGSize(width: image.width * scale, height: image.height * scale)
        let style = RunStyle(
          format: run.format, font: fonts.font(for: run.format), picture: RunStyle.Picture(image: image, size: size)
        )
        text.append(NSAttributedString(string: Self.imageCharacter, attributes: style.attributes))
      } else {
        text.append(attributed(run.text, run.format))
      }
    }
    // An empty paragraph gets a space to carry its height.
    if text.length == 0 { text.append(attributed(" ", paragraph.emptyLineFormat)) }
    return text
  }

  private func attributed(_ text: String, _ format: TextFormat) -> NSAttributedString {
    NSAttributedString(string: text, attributes: RunStyle(format: format, font: fonts.font(for: format)).attributes)
  }

  /// Puts a label at the indent of the first line, and finds where the text after it starts.
  private func place(
    _ label: ListLabel, at position: CGFloat, indent: CGFloat
  ) -> (label: TextLayout.Label, textStart: CGFloat) {
    let line = CTLineCreateWithAttributedString(attributed(label.text, label.format))
    let width = CTLineGetTypographicBounds(line, nil, nil, nil)
    let start: CGFloat
    switch label.alignment {
    case .start, .justified: start = position
    case .center: start = position - width / 2
    case .end: start = position - width
    }

    let end = max(0, start + width)
    let textStart: CGFloat
    switch label.separator {
    case .nothing: textStart = end
    case .space:
      let space = CTLineCreateWithAttributedString(attributed(" ", label.format))
      textStart = end + CTLineGetTypographicBounds(space, nil, nil, nil)
    case .tab: textStart = end < indent ? indent : ((end / Self.tabWidth).rounded(.down) + 1) * Self.tabWidth
    }
    return (TextLayout.Label(text: line, x: start), textStart)
  }

  private func addTabStops(to text: NSMutableAttributedString) {
    var interval = Self.tabWidth
    var customStops = [] as CFArray // Core Text has some of its own, which would come first.
    let style = withUnsafeBytes(of: &interval) { interval in
      withUnsafeBytes(of: &customStops) { customStops in
        let settings = [
          CTParagraphStyleSetting(
            spec: .defaultTabInterval, valueSize: interval.count, value: interval.baseAddress!
          ),
          CTParagraphStyleSetting(spec: .tabStops, valueSize: customStops.count, value: customStops.baseAddress!),
        ]
        return CTParagraphStyleCreate(settings, settings.count)
      }
    }
    let key = NSAttributedString.Key(kCTParagraphStyleAttributeName as String)
    text.addAttribute(key, value: style, range: NSRange(location: 0, length: text.length))
  }

  private func breakIntoLines(
    _ text: NSAttributedString, format: ParagraphFormat, width: CGFloat, firstLineStart: CGFloat, otherLinesStart: CGFloat
  ) -> [TextLayout.Line] {
    let typesetter = CTTypesetterCreateWithAttributedString(text)
    let characters = text.string as NSString
    var lines: [TextLayout.Line] = []
    var start = 0
    var top: CGFloat = 0

    while start < text.length {
      let indent = lines.isEmpty ? firstLineStart : otherLinesStart
      let room = width - indent
      let length = max(1, CTTypesetterSuggestLineBreakWithOffset(typesetter, start, Double(room), Double(indent)))
      let range = CFRange(location: start, length: length)
      var line = CTTypesetterCreateLineWithOffset(typesetter, range, Double(indent))
      start += length

      var x = indent
      switch format.alignment {
      case .start: break
      case .center: x += CTLineGetPenOffsetForFlush(line, 0.5, Double(room))
      case .end: x += CTLineGetPenOffsetForFlush(line, 1, Double(room))
      case .justified:
        // The last line, and a line the author ended, aren't stretched.
        let isLast = start >= text.length || characters.character(at: start - 1) == Self.lineBreak
        if !isLast { line = CTLineCreateJustifiedLine(line, 1, Double(room)) ?? line }
      }

      let height = lineHeight(line, format.lineSpacing)
      lines.append(
        TextLayout.Line(
          text: line, x: x, top: top, baseline: top + height.aboveBaseline,
          bottom: top + height.aboveBaseline + height.belowBaseline
        )
      )
      top = lines[lines.count - 1].bottom
    }
    return lines
  }

  /// Extra space goes above the text, as in Word.
  private func lineHeight(_ line: CTLine, _ spacing: LineSpacing) -> (aboveBaseline: CGFloat, belowBaseline: CGFloat) {
    var ascent: CGFloat = 0
    var descent: CGFloat = 0
    var leading: CGFloat = 0
    var pictureHeight: CGFloat = 0
    for run in CTLineGetGlyphRuns(line) as! [CTRun] {
      guard let style = (CTRunGetAttributes(run) as NSDictionary)[RunStyle.key.rawValue] as? RunStyle else { continue }
      if let picture = style.picture {
        pictureHeight = max(pictureHeight, picture.size.height)
        continue
      }
      ascent = max(ascent, CTFontGetAscent(style.font))
      descent = max(descent, CTFontGetDescent(style.font))
      // Extra space between lines that some fonts ask for, such as the one for Calibri.
      leading = max(leading, CTFontGetLeading(style.font))
    }

    let normalHeight = ascent + descent + leading
    let height: CGFloat
    switch spacing {
    case .multiple(let factor): height = normalHeight * factor
    case .exactly(let exact): height = exact
    case .atLeast(let minimum): height = max(normalHeight, minimum)
    }
    return (max(height - descent, pictureHeight), descent)
  }

  /// Unicode's "object replacement character", which stands for something that isn't text.
  private static let imageCharacter = "\u{FFFC}"
  private static let lineBreak = unichar(10)

  /// Keeps text readable if the indents of a paragraph leave hardly any room.
  private static let minWidth: CGFloat = 36

  /// Half an inch, the default in Word.
  private static let tabWidth: CGFloat = 36
}
