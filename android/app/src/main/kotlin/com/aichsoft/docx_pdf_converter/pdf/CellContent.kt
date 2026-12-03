package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Canvas
import com.aichsoft.docx_pdf_converter.document.DocxBlock
import com.aichsoft.docx_pdf_converter.document.DocxParagraph
import com.aichsoft.docx_pdf_converter.document.DocxTable

/** The paragraphs and tables in a table cell, laid out below each other in [width] twips. */
internal class CellContent(blocks: List<DocxBlock>, private val width: Int, private val paragraphLayout: ParagraphLayout) {
    private val items = mutableListOf<Item>()

    var height = 0
        private set

    init {
        blocks.forEach { block ->
            when (block) {
                is DocxParagraph -> addParagraph(block)
                is DocxTable -> addTable(block)
            }
        }
    }

    private fun addParagraph(paragraph: DocxParagraph) {
        val layout = paragraphLayout.create(paragraph, width)
        height += paragraph.format.spaceBefore
        items += Item(height, List(layout.lineCount, layout::getLineBottom)) { layout.draw(it) }
        height += layout.height + paragraph.format.spaceAfter
    }

    private fun addTable(table: DocxTable) {
        val area = PictureArea(width)
        val rowBottoms = mutableListOf<Int>()
        TableWriter(table, area, width, paragraphLayout).draw { rowBottoms += area.usedHeight }
        val picture = area.finish()
        items += Item(height, rowBottoms) { it.drawPicture(picture) }
        height += area.usedHeight
    }

    /**
     * Finds how far the content can be drawn if it starts at [from] and [room] is available, without
     * cutting through a line of text. With [force], at least one line is included even if it doesn't fit.
     */
    fun findBreak(from: Int, room: Int, force: Boolean): Int {
        if (height - from <= room) return height
        val breaks = items.flatMap { item -> item.breaks.map { item.top + it } }.filter { it > from }
        return breaks.lastOrNull { it - from <= room } ?: if (force) breaks.firstOrNull() ?: height else from
    }

    /** Draws the content between [from] and [to], with [from] at the top of the canvas. */
    fun draw(canvas: Canvas, from: Int, to: Int) {
        items.filter { it.top < to && it.bottom > from }.forEach { item ->
            canvas.save()
            canvas.translate(0f, (item.top - from).toFloat())
            if (item.top < from || item.bottom > to) canvas.clipRect(0, from - item.top, width, to - item.top)
            item.draw(canvas)
            canvas.restore()
        }
    }

    /** A paragraph or table. [breaks] are the places below which a new page can start, measured from [top]. */
    private class Item(val top: Int, val breaks: List<Int>, val draw: (Canvas) -> Unit) {
        val bottom = top + (breaks.lastOrNull() ?: 0)
    }
}
