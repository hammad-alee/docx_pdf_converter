package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.pdf.PdfDocument
import android.text.Layout

/** Fills the pages of a PDF from top to bottom. All sizes are in points (1/72 inch). */
internal class PdfPageWriter(private val pdf: PdfDocument) {
    var pageCount = 0
        private set

    private var page = createPage()
    private var usedHeight = 0

    val isEmpty: Boolean get() = usedHeight == 0

    fun hasRoomFor(height: Int): Boolean = usedHeight + height <= CONTENT_HEIGHT

    /** Does nothing if the current page is still empty. */
    fun startNewPage() {
        if (isEmpty) return
        pdf.finishPage(page)
        page = createPage()
        usedHeight = 0
    }

    fun addSpace(height: Int) {
        usedHeight += height
    }

    /** Draws the lines of [layout] from [firstLine] up to, but not including, [endLine]. */
    fun drawLines(layout: Layout, firstLine: Int, endLine: Int) {
        val top = layout.getLineTop(firstLine)
        val bottom = layout.getLineTop(endLine)
        val canvas = page.canvas
        canvas.save()
        canvas.translate(MARGIN.toFloat(), (MARGIN + usedHeight - top).toFloat())
        // A layout always draws itself completely, so the lines for other pages are clipped off.
        canvas.clipRect(-MARGIN, top, CONTENT_WIDTH + MARGIN, bottom)
        layout.draw(canvas)
        canvas.restore()
        usedHeight += bottom - top
    }

    fun finish() = pdf.finishPage(page)

    private fun createPage(): PdfDocument.Page {
        pageCount++
        return pdf.startPage(PdfDocument.PageInfo.Builder(PAGE_WIDTH, PAGE_HEIGHT, pageCount).create())
    }

    companion object {
        // A4 with margins of one inch, the default in Word.
        private const val PAGE_WIDTH = 595
        private const val PAGE_HEIGHT = 842
        private const val MARGIN = 72
        private const val CONTENT_HEIGHT = PAGE_HEIGHT - 2 * MARGIN
        const val CONTENT_WIDTH = PAGE_WIDTH - 2 * MARGIN
    }
}
