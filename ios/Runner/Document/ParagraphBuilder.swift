/// Collects one paragraph while its XML is being read.
final class ParagraphBuilder {
  var properties = ParagraphProperties()

  /// Formatting set on the current run itself.
  var runProperties = RunProperties()

  private(set) var followsPageBreak = false

  private let styles: DocxStyles
  private let numbering: ListNumbering
  private let pages: PageCounter
  private let tableStyle: DocxStyles.Style?
  private var runs: [DocxRun] = []
  private var startPage: Int?

  /// True once the text before a page break has become a paragraph of its own.
  private var isContinuation = false

  // Looked up when it is first needed, because the properties are read before any text.
  private lazy var style = styles.paragraphStyle(properties.styleId, tableStyle: tableStyle)
  private lazy var resolvedProperties = resolveProperties()

  /// `tableStyle` is the formatting its table cell gives the paragraph.
  init(styles: DocxStyles, numbering: ListNumbering, pages: PageCounter, tableStyle: DocxStyles.Style?) {
    self.styles = styles
    self.numbering = numbering
    self.pages = pages
    self.tableStyle = tableStyle
  }

  /// Images count as well.
  var hasContent: Bool { !runs.isEmpty }
  var hasContextualSpacing: Bool { resolvedProperties.contextualSpacing ?? false }

  func append(_ text: String) {
    startPage = startPage ?? pages.page
    let format = textFormat(runProperties)
    // Word often splits a sentence into many runs with the same formatting.
    if let last = runs.last, last.image == nil, last.format == format {
      runs[runs.count - 1].text += text
    } else {
      runs.append(DocxRun(text: text, format: format))
    }
  }

  func append(_ image: DocxImage) {
    startPage = startPage ?? pages.page
    runs.append(DocxRun(text: "", image: image))
  }

  func continueAfterPageBreak() {
    followsPageBreak = true
    runs.removeAll()
    startPage = nil
  }

  func build(followsPendingBreak: Bool) -> DocxParagraph {
    var paragraph = DocxParagraph(
      runs: runs,
      headingLevel: style.headingLevel,
      page: startPage ?? pages.page,
      pageBreakBefore: followsPendingBreak || (resolvedProperties.pageBreakBefore ?? false),
      format: resolvedProperties.format,
      emptyLineFormat: textFormat(properties.mark)
    )
    if isContinuation {
      // Text that continues after a page break isn't a first line.
      paragraph.format.firstLineIndent = 0
    } else {
      paragraph.label = createLabel()
    }
    isContinuation = true
    return paragraph
  }

  private func resolveProperties() -> ParagraphProperties {
    // A paragraph can also change only its level in the list of its style.
    let resolved = properties.inheriting(style.paragraph)
    guard properties.listId != nil || properties.listLevel != nil else { return resolved }

    var direct = properties
    direct.listId = resolved.listId
    direct.listLevel = resolved.listLevel
    return numbering.addListIndents(to: direct).inheriting(style.paragraph)
  }

  private func createLabel() -> ListLabel? {
    guard let level = numbering.level(of: resolvedProperties),
      let text = numbering.nextLabel(for: resolvedProperties)
    else { return nil }
    let format = textFormat(level.run.inheriting(properties.mark))
    return ListLabel(text: text, format: format, alignment: level.alignment, separator: level.separator)
  }

  /// Formatting on the run itself wins from its character style, which wins from the paragraph's style.
  private func textFormat(_ direct: RunProperties) -> TextFormat {
    let paragraphStyle = style.run
    let characterStyle = styles.characterStyle(direct.styleId).run
    let resolved = direct.inheriting(characterStyle).inheriting(paragraphStyle)

    // If both styles turn one of these on, they cancel out, as they do in Word.
    func toggle(_ property: (RunProperties) -> Bool?) -> Bool {
      property(direct) ?? ((property(characterStyle) ?? false) != (property(paragraphStyle) ?? false))
    }

    let standard = TextFormat()
    return TextFormat(
      bold: toggle(\.bold),
      italic: toggle(\.italic),
      underline: resolved.underline ?? false,
      strikethrough: toggle(\.strikethrough),
      color: resolved.color ?? .black,
      background: resolved.background == .transparent ? nil : resolved.background,
      size: resolved.size ?? standard.size,
      font: styles.fontName(resolved.font) ?? standard.font
    )
  }
}
