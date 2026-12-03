package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.pdf.PdfDocument
import android.text.Layout
import com.aichsoft.docx_pdf_converter.document.DocxDocument
import com.aichsoft.docx_pdf_converter.document.DocxParagraph
import java.io.File

class PdfGenerator {

    fun generate(document: DocxDocument, output: File, onProgress: (Int) -> Unit): Int {
        val pdf = PdfDocument()
        try {
            val pages = PdfPageWriter(pdf)
            try {
                drawParagraphs(document.paragraphs, pages, onProgress)
            } finally {
                pages.finish()
            }
            output.outputStream().buffered().use(pdf::writeTo)
            throwIfInterrupted()
            return pages.pageCount
        } finally {
            pdf.close()
        }
    }

    private fun drawParagraphs(paragraphs: List<DocxParagraph>, pages: PdfPageWriter, onProgress: (Int) -> Unit) {
        val paragraphLayout = ParagraphLayout(PdfPageWriter.CONTENT_WIDTH)
        var reportedPercent = 0
        paragraphs.forEachIndexed { index, paragraph ->
            throwIfInterrupted()
            val layout = paragraphLayout.create(paragraph)
            // A heading shouldn't be left at the bottom of a page without its text.
            val isStrandedHeading =
                paragraph.headingLevel != null && !pages.hasRoomFor(layout.height + SPACE_BELOW_HEADING)
            if (paragraph.pageBreakBefore || isStrandedHeading) pages.startNewPage()

            drawLines(layout, pages)
            pages.addSpace(PARAGRAPH_SPACING)

            val percent = (index + 1) * 100 / paragraphs.size
            if (percent > reportedPercent) {
                reportedPercent = percent
                onProgress(percent)
            }
        }
    }

    /** Draws a paragraph, continuing on the next page whenever the current one is full. */
    private fun drawLines(layout: Layout, pages: PdfPageWriter) {
        var firstLine = 0
        while (firstLine < layout.lineCount) {
            val top = layout.getLineTop(firstLine)
            var endLine = firstLine
            while (endLine < layout.lineCount && pages.hasRoomFor(layout.getLineBottom(endLine) - top)) endLine++

            // A line taller than a whole page is drawn anyway, or it would be moved on forever.
            if (endLine == firstLine && pages.isEmpty) endLine++

            if (endLine > firstLine) pages.drawLines(layout, firstLine, endLine)
            if (endLine < layout.lineCount) pages.startNewPage()
            firstLine = endLine
        }
    }

    private fun throwIfInterrupted() {
        if (Thread.interrupted()) throw InterruptedException()
    }

    private companion object {
        const val PARAGRAPH_SPACING = 8
        const val SPACE_BELOW_HEADING = 40
    }
}
