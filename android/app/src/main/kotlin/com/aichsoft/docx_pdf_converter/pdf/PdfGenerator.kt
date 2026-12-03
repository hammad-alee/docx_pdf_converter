package com.aichsoft.docx_pdf_converter.pdf

import android.content.res.AssetManager
import android.graphics.pdf.PdfDocument
import android.text.Layout
import com.aichsoft.docx_pdf_converter.document.DocxDocument
import com.aichsoft.docx_pdf_converter.document.DocxParagraph
import com.aichsoft.docx_pdf_converter.document.DocxTable
import java.io.File

class PdfGenerator(assets: AssetManager) {
    private val fonts = FontLibrary(assets)

    /**
     * Writes [document], which was read from [source], to [output] and returns the number of pages.
     * [onProgress] receives a percentage.
     */
    fun generate(document: DocxDocument, source: File, output: File, onProgress: (Int) -> Unit): Int {
        val images = document.paragraphs.flatMap { it.runs }.mapNotNull { it.image }
        return ImageLoader(source, images).use { imageLoader ->
            val pdf = PdfDocument()
            try {
                val pages = PdfPageWriter(pdf, document.pageSetup)
                try {
                    drawBlocks(document, pages, imageLoader, onProgress)
                } finally {
                    pages.finish()
                }
                output.outputStream().buffered().use(pdf::writeTo)
                throwIfInterrupted()
                pages.pageCount
            } finally {
                pdf.close()
            }
        }
    }

    private fun drawBlocks(
        document: DocxDocument,
        pages: PdfPageWriter,
        imageLoader: ImageLoader,
        onProgress: (Int) -> Unit,
    ) {
        val width = document.pageSetup.contentWidth
        val paragraphLayout = ParagraphLayout(document.pageSetup.contentHeight, imageLoader, fonts)
        // Each row counts as a step, because a table can be as long as the whole document.
        val stepCount = document.blocks.sumOf { if (it is DocxTable) it.rows.size else 1 }
        var stepsDone = 0
        val onStepDone = {
            throwIfInterrupted()
            val previousPercent = stepsDone * 100 / stepCount
            stepsDone++
            val percent = stepsDone * 100 / stepCount
            if (percent > previousPercent) onProgress(percent)
        }

        document.blocks.forEach { block ->
            if (block.pageBreakBefore) pages.startNewPage()
            when (block) {
                is DocxParagraph -> {
                    drawParagraph(block, paragraphLayout.create(block, width), pages)
                    onStepDone()
                }
                is DocxTable -> TableWriter(block, pages, width, paragraphLayout).draw(onStepDone)
            }
        }
    }

    private fun drawParagraph(paragraph: DocxParagraph, layout: Layout, pages: PdfPageWriter) {
        val format = paragraph.format
        // A heading shouldn't be left at the bottom of a page without its text.
        val neededHeight = format.spaceBefore + layout.height + format.spaceAfter + ROOM_FOR_NEXT
        if (format.keepWithNext && !pages.hasRoomFor(neededHeight)) pages.startNewPage()

        pages.addSpace(format.spaceBefore)
        drawLines(layout, pages)
        pages.addSpace(format.spaceAfter)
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
        /** About two lines of text, in twips. */
        const val ROOM_FOR_NEXT = 600
    }
}
