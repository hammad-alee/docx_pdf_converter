package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** Reads the main text of a document, word/document.xml. */
internal class BodyReader(
    private val parser: XmlPullParser,
    private val styles: DocxStyles,
    private val numbering: ListNumbering,
    private val pages: PageCounter,
    imageParts: Map<String, String>,
) {
    val blocks = mutableListOf<DocxBlock>()

    /** The page setup of the last section. One size is used for all pages. */
    var pageSetup = PageSetup()
        private set

    private val pictureReader = PictureReader(parser, imageParts)

    // Stacks, because a text box puts paragraphs inside another paragraph, and a cell can contain a table.
    private val openParagraphs = ArrayDeque<ParagraphBuilder>()
    private val openTables = ArrayDeque<TableBuilder>()

    /** The paragraph directly before the next one, or null if something else is in between. */
    private var previousParagraph: ParagraphBuilder? = null
    private var pageBreakPending = false
    private var sectionStart = 0

    private val currentCell: TableBuilder.Cell? get() = openTables.lastOrNull()?.currentCell
    private val currentBlocks: MutableList<DocxBlock> get() = currentCell?.blocks ?: blocks

    fun read(): BodyReader {
        parser.nextTag()
        if (parser.name != "document") throw DocxException(DocxError.INVALID_DOCUMENT)

        while (parser.next() != XmlPullParser.END_DOCUMENT) {
            when (parser.eventType) {
                XmlPullParser.START_TAG -> {
                    onTextStart(openParagraphs.lastOrNull())
                    if (parser.eventType == XmlPullParser.START_TAG) openTables.lastOrNull()?.let(::onTableStart)
                }
                XmlPullParser.END_TAG -> onEnd()
            }
        }
        return this
    }

    private fun onTextStart(current: ParagraphBuilder?) {
        when (parser.name) {
            "p" -> openParagraphs.addLast(ParagraphBuilder(styles, numbering, pages, currentCell?.style))
            "pPr" -> ParagraphProperties.read(parser).let { current?.properties = it }
            "r" -> current?.runProperties = RunProperties()
            "rPr" -> RunProperties.read(parser).let { current?.runProperties = it }
            "t" -> current?.append(parser.nextText())
            "tab" -> current?.append("\t")
            "br", "cr" -> when (parser.attribute("type")) {
                null, "textWrapping" -> current?.append("\n")
                "page" -> current?.let(::onPageBreak)
            }
            "noBreakHyphen" -> current?.append(NON_BREAKING_HYPHEN)
            "pic" -> pictureReader.read()?.let { current?.append(it) }
            "lastRenderedPageBreak" -> pages.onPageBreak()
            "sectPr" -> onSectionEnd(SectionProperties.read(parser))
            "tbl" -> {
                openTables.addLast(TableBuilder(styles, pageBreakBefore = pageBreakPending && openTables.isEmpty()))
                pageBreakPending = false
            }
            in SKIPPED_ELEMENTS -> parser.skipElement()
        }
    }

    private fun onTableStart(table: TableBuilder) {
        when (parser.name) {
            "tblPr" -> table.properties = TableProperties.read(parser)
            "tblGrid" -> {
                val widths = mutableListOf<Int>()
                parser.forEachChild { if (parser.name == "gridCol") widths += parser.twips("w") ?: 0 }
                table.columnWidths = widths
            }
            "tr" -> {
                pages.onRowStart()
                table.startRow()
            }
            "gridBefore" -> table.currentRow?.skippedColumns = parser.number("val") ?: 0
            "trHeight" -> table.currentRow?.minHeight = parser.twips("val")?.coerceAtLeast(0) ?: 0
            "tblHeader" -> table.currentRow?.isHeader = parser.isOn()
            "tc" -> {
                pages.onCellStart()
                table.startCell()
                previousParagraph = null
            }
            "tcPr" -> CellProperties.read(parser).let { table.currentCell?.properties = it }
        }
    }

    private fun onEnd() {
        when (parser.name) {
            "p" -> onParagraphEnd(openParagraphs.removeLast())
            "tr" -> pages.onRowEnd()
            "tbl" -> {
                val table = openTables.removeLast().build()
                currentBlocks += table
                previousParagraph = null
            }
        }
    }

    private fun onPageBreak(paragraph: ParagraphBuilder) {
        if (openTables.isNotEmpty()) return // Word ignores page breaks inside a table.
        // The text after the break becomes a paragraph of its own.
        if (paragraph.hasContent) addParagraph(paragraph)
        paragraph.continueAfterPageBreak()
        pageBreakPending = true
    }

    private fun onParagraphEnd(paragraph: ParagraphBuilder) {
        // Nothing after a page break means the break belongs to the next paragraph.
        if (paragraph.hasContent || !paragraph.followsPageBreak) addParagraph(paragraph)
        paragraph.properties.section?.let(::onSectionEnd)
    }

    private fun addParagraph(builder: ParagraphBuilder) {
        var paragraph = builder.build(pageBreakPending)
        pageBreakPending = false

        // "Don't add space between paragraphs of the same style", which Word uses for lists.
        val previous = previousParagraph
        val last = currentBlocks.lastOrNull()
        if (last is DocxParagraph && previous?.properties?.styleId == builder.properties.styleId) {
            if (previous?.hasContextualSpacing == true) {
                currentBlocks[currentBlocks.lastIndex] = last.copy(format = last.format.copy(spaceAfter = 0))
            }
            if (builder.hasContextualSpacing) {
                paragraph = paragraph.copy(format = paragraph.format.copy(spaceBefore = 0))
            }
        }
        previousParagraph = builder
        currentBlocks += paragraph
    }

    /** A section's properties come after its content, so its first block is updated afterwards. */
    private fun onSectionEnd(section: SectionProperties) {
        pageSetup = section.pageSetup
        if (section.startsNewPage && sectionStart in 1..blocks.lastIndex) {
            blocks[sectionStart] = when (val first = blocks[sectionStart]) {
                is DocxParagraph -> first.copy(pageBreakBefore = true)
                is DocxTable -> first.copy(pageBreakBefore = true)
            }
        }
        sectionStart = blocks.size
    }

    private companion object {
        const val NON_BREAKING_HYPHEN = "\u2011"

        val SKIPPED_ELEMENTS = setOf(
            "moveFrom", // The old copy of text that was moved.
            "Fallback", // A second copy of a text box, for old Word versions.
            "tblPrEx", // Formatting of a table that another table was merged into.
        )
    }
}
