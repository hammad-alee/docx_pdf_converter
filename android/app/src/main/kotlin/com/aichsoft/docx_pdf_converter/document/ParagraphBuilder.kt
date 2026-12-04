package com.aichsoft.docx_pdf_converter.document

/** Collects one paragraph while its XML is being read. [tableStyle] is the formatting its table cell gives it. */
internal class ParagraphBuilder(
    private val styles: DocxStyles,
    private val numbering: ListNumbering,
    private val pages: PageCounter,
    tableStyle: DocxStyles.Style?,
) {
    var properties = ParagraphProperties()

    /** Formatting set on the current run itself. */
    var runProperties = RunProperties()

    var followsPageBreak = false
        private set

    private val runs = mutableListOf<DocxRun>()
    private var startPage: Int? = null

    /** True once the text before a page break has become a paragraph of its own. */
    private var isContinuation = false

    /** Images count as well. */
    val hasContent: Boolean get() = runs.isNotEmpty()
    val hasContextualSpacing: Boolean get() = resolvedProperties.contextualSpacing ?: false

    // Looked up when it is first needed, because the properties are read before any text.
    private val style by lazy { styles.paragraphStyle(properties.styleId, tableStyle) }

    private val resolvedProperties by lazy {
        // A paragraph can also change only its level in the list of its style.
        val list = properties.inherit(style.paragraph)
        val changesList = properties.listId != null || properties.listLevel != null
        if (changesList) {
            numbering.addListIndents(properties.copy(listId = list.listId, listLevel = list.listLevel))
                .inherit(style.paragraph)
        } else {
            list
        }
    }

    fun append(text: String) {
        if (startPage == null) startPage = pages.page
        val format = textFormat(runProperties)
        // Word often splits a sentence into many runs with the same formatting.
        val previous = runs.lastOrNull()
        if (previous != null && previous.image == null && previous.format == format) {
            runs[runs.lastIndex] = previous.copy(text = previous.text + text)
        } else {
            runs += DocxRun(text, format)
        }
    }

    fun append(image: DocxImage) {
        if (startPage == null) startPage = pages.page
        runs += DocxRun(text = "", image = image)
    }

    fun continueAfterPageBreak() {
        followsPageBreak = true
        runs.clear()
        startPage = null
    }

    fun build(followsPendingBreak: Boolean): DocxParagraph {
        val format = resolvedProperties.toFormat()
        val paragraph = DocxParagraph(
            runs = runs.toList(),
            headingLevel = style.headingLevel,
            page = startPage ?: pages.page,
            pageBreakBefore = followsPendingBreak || (resolvedProperties.pageBreakBefore ?: false),
            // Text that continues after a page break isn't a first line.
            format = if (isContinuation) format.copy(firstLineIndent = 0) else format,
            label = if (isContinuation) null else createLabel(),
            emptyLineFormat = textFormat(properties.mark),
        )
        isContinuation = true
        return paragraph
    }

    private fun createLabel(): ListLabel? {
        val level = numbering.levelOf(resolvedProperties) ?: return null
        val text = numbering.nextLabel(resolvedProperties) ?: return null
        return ListLabel(text, textFormat(level.run.inherit(properties.mark)), level.alignment, level.separator)
    }

    /** Formatting on the run itself wins from its character style, which wins from the paragraph's style. */
    private fun textFormat(direct: RunProperties): TextFormat {
        val paragraphStyle = style.run
        val characterStyle = styles.characterStyle(direct.styleId).run
        val resolved = direct.inherit(characterStyle).inherit(paragraphStyle)

        // If both styles turn one of these on, they cancel out, as they do in Word.
        fun toggle(property: (RunProperties) -> Boolean?): Boolean =
            property(direct) ?: ((property(characterStyle) ?: false) != (property(paragraphStyle) ?: false))

        return TextFormat(
            bold = toggle { it.bold },
            italic = toggle { it.italic },
            strikethrough = toggle { it.strikethrough },
            underline = resolved.underline ?: false,
            color = resolved.color ?: BLACK,
            background = resolved.background?.takeIf { it != 0 },
            size = resolved.size ?: DEFAULT_TEXT_SIZE,
            font = styles.fontName(resolved.font) ?: DEFAULT_FONT,
        )
    }
}
