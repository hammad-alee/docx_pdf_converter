package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Canvas
import android.graphics.pdf.PdfDocument
import android.text.Layout
import com.aichsoft.docx_pdf_converter.document.PageSetup
import kotlin.math.roundToInt

/** Fills the pages of a PDF from top to bottom. All sizes are in twips, as in Word. */
internal class PdfPageWriter(private val pdf: PdfDocument, private val setup: PageSetup) : PageArea {
    var pageCount = 0
        private set

    private var page = createPage()
    override val contentHeight = setup.contentHeight
    override var usedHeight = 0
        private set

    val isEmpty: Boolean get() = usedHeight == 0

    /** Does nothing if the current page is still empty. */
    override fun startNewPage() {
        if (isEmpty) return
        pdf.finishPage(page)
        page = createPage()
        usedHeight = 0
    }

    override fun addSpace(height: Int) {
        usedHeight += height
    }

    override fun draw(action: (Canvas) -> Unit) {
        val canvas = page.canvas
        canvas.save()
        canvas.translate(setup.marginLeft.toFloat(), setup.marginTop.toFloat())
        action(canvas)
        canvas.restore()
    }

    /** Draws the lines of [layout] from [firstLine] up to, but not including, [endLine]. */
    fun drawLines(layout: Layout, firstLine: Int, endLine: Int) {
        val top = layout.getLineTop(firstLine)
        val bottom = layout.getLineTop(endLine)
        draw { canvas ->
            canvas.translate(0f, (usedHeight - top).toFloat())
            // A layout always draws itself completely, so the lines for other pages are clipped off.
            canvas.clipRect(-setup.marginLeft, top, setup.contentWidth + setup.marginRight, bottom)
            layout.draw(canvas)
        }
        usedHeight += bottom - top
    }

    fun finish() = pdf.finishPage(page)

    private fun createPage(): PdfDocument.Page {
        pageCount++
        val info = PdfDocument.PageInfo.Builder(toPoints(setup.width), toPoints(setup.height), pageCount).create()
        return pdf.startPage(info).apply { canvas.scale(1f / TWIPS_PER_POINT, 1f / TWIPS_PER_POINT) }
    }

    /** PdfDocument measures pages in points. */
    private fun toPoints(twips: Int): Int = (twips.toFloat() / TWIPS_PER_POINT).roundToInt()

    private companion object {
        const val TWIPS_PER_POINT = 20
    }
}
