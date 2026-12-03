package com.aichsoft.docx_pdf_converter.document

/** The content of a Word document. [pageCount] is null if the file doesn't say where its pages break. */
data class DocxDocument(val paragraphs: List<DocxParagraph>, val pageCount: Int?)

/**
 * One paragraph. [headingLevel] is 1 to 9 for headings and null for normal text.
 * [page] is the page the paragraph starts on in Word. [pageBreakBefore] is true if the author
 * chose to start a new page there, rather than the previous page being full.
 */
data class DocxParagraph(
    val runs: List<DocxRun>,
    val headingLevel: Int? = null,
    val page: Int = 1,
    val pageBreakBefore: Boolean = false,
) {
    val text: String get() = runs.joinToString("") { it.text }
}

/** A piece of text with the same formatting throughout. */
data class DocxRun(val text: String, val bold: Boolean = false, val italic: Boolean = false)
