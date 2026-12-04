package com.aichsoft.docx_pdf_converter.document

// Sizes and distances are in twips, the unit Word uses. One twip is 1/20 of a point.

/** The content of a Word document. [pageCount] is null if the file doesn't say where its pages break. */
data class DocxDocument(
    val blocks: List<DocxBlock>,
    val pageCount: Int?,
    val pageSetup: PageSetup = PageSetup(),
) {
    /** All paragraphs in reading order, including those in tables. */
    val paragraphs: List<DocxParagraph> by lazy { blocks.flatMap { it.allParagraphs() } }

    private fun DocxBlock.allParagraphs(): List<DocxParagraph> = when (this) {
        is DocxParagraph -> listOf(this)
        is DocxTable -> rows.flatMap { it.cells }.flatMap { it.blocks }.flatMap { it.allParagraphs() }
    }
}

/** A part of the document that takes up the full width: a paragraph or a table. */
sealed interface DocxBlock {
    /** True if the author chose to start a new page here, rather than the previous page being full. */
    val pageBreakBefore: Boolean
}

/** The size and margins of the pages. The default is A4 with margins of one inch. */
data class PageSetup(
    val width: Int = 11906,
    val height: Int = 16838,
    val marginTop: Int = 1440,
    val marginBottom: Int = 1440,
    val marginLeft: Int = 1440,
    val marginRight: Int = 1440,
) {
    val contentWidth: Int get() = width - marginLeft - marginRight
    val contentHeight: Int get() = height - marginTop - marginBottom
}

/**
 * One paragraph. [headingLevel] is 1 to 9 for headings and null for normal text.
 * [page] is the page the paragraph starts on in Word.
 * [label] is the number or bullet of a list item.
 * [emptyLineFormat] decides the height of a paragraph without text.
 */
data class DocxParagraph(
    val runs: List<DocxRun>,
    val headingLevel: Int? = null,
    val page: Int = 1,
    override val pageBreakBefore: Boolean = false,
    val format: ParagraphFormat = ParagraphFormat(),
    val label: ListLabel? = null,
    val emptyLineFormat: TextFormat = TextFormat(),
) : DocxBlock {
    val text: String get() = runs.joinToString("") { it.text }
}

/** The number or bullet in front of a list item. [alignment] says which side of it is at the first line indent. */
data class ListLabel(
    val text: String,
    val format: TextFormat = TextFormat(),
    val alignment: Alignment = Alignment.START,
    val separator: LabelSeparator = LabelSeparator.TAB,
)

/** What comes between the label and the text of a list item. */
enum class LabelSeparator { TAB, SPACE, NOTHING }

/** A piece of text with the same formatting throughout, or an [image] between the text. */
data class DocxRun(val text: String, val format: TextFormat = TextFormat(), val image: DocxImage? = null)

/** A picture stored in the .docx under the name [part], and the size it is shown at. */
data class DocxImage(val part: String, val width: Int, val height: Int, val crop: Crop = Crop())

/** How much of each side of a picture is cut off, from 0 to 1. */
data class Crop(val left: Float = 0f, val top: Float = 0f, val right: Float = 0f, val bottom: Float = 0f)

/** Colors are ARGB values. [background] is the highlight color, or null if there is none. */
data class TextFormat(
    val bold: Boolean = false,
    val italic: Boolean = false,
    val underline: Boolean = false,
    val strikethrough: Boolean = false,
    val color: Int = BLACK,
    val background: Int? = null,
    val size: Int = DEFAULT_TEXT_SIZE,
    val font: String = DEFAULT_FONT,
)

/** [firstLineIndent] is added to [indentLeft] for the first line, and is negative for a hanging indent. */
data class ParagraphFormat(
    val alignment: Alignment = Alignment.START,
    val indentLeft: Int = 0,
    val indentRight: Int = 0,
    val firstLineIndent: Int = 0,
    val spaceBefore: Int = 0,
    val spaceAfter: Int = 0,
    val lineSpacing: LineSpacing = LineSpacing.Multiple(1f),
    val keepWithNext: Boolean = false,
)

enum class Alignment { START, CENTER, END, JUSTIFIED }

sealed interface LineSpacing {
    /** A multiple of the normal height of the line. */
    data class Multiple(val factor: Float) : LineSpacing

    data class Exactly(val height: Int) : LineSpacing

    data class AtLeast(val height: Int) : LineSpacing
}

internal const val BLACK = 0xFF000000.toInt()

/** Says explicitly that there is no background color, where null means that it isn't set. */
internal const val TRANSPARENT = 0

/** Word uses 10 points if a document doesn't set a text size. */
internal const val DEFAULT_TEXT_SIZE = 200

/** The font Word uses if a document doesn't set one. */
internal const val DEFAULT_FONT = "Times New Roman"
