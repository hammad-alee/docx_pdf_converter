package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Canvas
import android.graphics.Paint
import com.aichsoft.docx_pdf_converter.document.Alignment
import com.aichsoft.docx_pdf_converter.document.Border
import com.aichsoft.docx_pdf_converter.document.DocxCell
import com.aichsoft.docx_pdf_converter.document.DocxRow
import com.aichsoft.docx_pdf_converter.document.DocxTable
import com.aichsoft.docx_pdf_converter.document.VerticalAlignment

/** Draws a table row by row, and continues it on the next page whenever the current one is full. */
internal class TableWriter(
    private val table: DocxTable,
    private val area: PageArea,
    availableWidth: Int,
    private val paragraphLayout: ParagraphLayout,
) {
    /** The left side of each column, and the right side of the last one. */
    private val columnEdges: List<Int>

    /** Cells that aren't finished yet. Merged cells stay open for several rows. */
    private val openCells = mutableListOf<OpenCell>()

    private val headerRows = table.rows.takeWhile { it.isHeader }.takeIf { it.size < table.rows.size }.orEmpty()

    /** Where the rows start on this page, which is below the header rows if they are repeated. */
    private var pageTop = 0
    private val isPageFresh: Boolean get() = area.usedHeight == pageTop

    init {
        val totalWidth = table.columnWidths.sum()
        val scale = if (totalWidth > availableWidth) availableWidth.toFloat() / totalWidth else 1f
        val spaceLeft = (availableWidth - totalWidth).coerceAtLeast(0)
        val left = when (table.alignment) {
            Alignment.START, Alignment.JUSTIFIED -> table.indent.coerceIn(0, spaceLeft)
            Alignment.CENTER -> spaceLeft / 2
            Alignment.END -> spaceLeft
        }
        columnEdges = table.columnWidths.runningFold(0) { edge, width -> edge + width }.map { left + (it * scale).toInt() }
    }

    /** Runs [onRowDone] after each row. */
    fun draw(onRowDone: () -> Unit) {
        table.rows.forEachIndexed { index, row ->
            drawRow(row, repeatHeader = index >= headerRows.size)
            onRowDone()
        }
        // A damaged table can end while a merged cell is still open.
        closeCells(openCells.toList())
    }

    private fun drawRow(row: DocxRow, repeatHeader: Boolean) {
        row.cells.mapTo(openCells, ::openCell)

        var height = rowHeight(row.minHeight)
        while (!area.hasRoomFor(height)) {
            // A row is kept together if it fits on a page. Otherwise it is split between lines of text.
            val isMoved = !isPageFresh && height <= area.contentHeight - headerHeight(repeatHeader)
            if (!isMoved) area.addSpace(area.contentHeight - area.usedHeight)
            drawCells(openCells.filter { it.top < area.usedHeight }, isEnd = false)
            startNewPage(repeatHeader)
            height = rowHeight(if (isMoved) row.minHeight else 0)
        }

        area.addSpace(height)
        openCells.forEach { it.rowsLeft-- }
        closeCells(openCells.filter { it.rowsLeft <= 0 })
    }

    /** The room needed by all cells that end in this row. */
    private fun rowHeight(minHeight: Int): Int {
        val endingCells = openCells.filter { it.rowsLeft == 1 }
        val needed = endingCells.maxOfOrNull { it.remainingHeight - (area.usedHeight - it.top) } ?: 0
        return maxOf(needed, minHeight.coerceAtMost(area.contentHeight / 2), 0)
    }

    private fun startNewPage(repeatHeader: Boolean) {
        area.startNewPage()
        if (headerHeight(repeatHeader) > 0) {
            TableWriter(table.copy(rows = headerRows, indent = columnEdges.first()), area, columnEdges.last(), paragraphLayout).draw {}
        }
        pageTop = area.usedHeight
        openCells.forEach { it.top = pageTop }
    }

    private fun openCell(cell: DocxCell): OpenCell {
        val left = columnEdges[cell.column]
        val right = columnEdges[(cell.column + cell.columnSpan).coerceAtMost(columnEdges.lastIndex)]
        val contentWidth = (right - left - cell.margins.left - cell.margins.right).coerceAtLeast(MIN_CONTENT_WIDTH)
        return OpenCell(cell, left, right, CellContent(cell.blocks, contentWidth, paragraphLayout), area.usedHeight)
    }

    private fun closeCells(cells: List<OpenCell>) {
        drawCells(cells, isEnd = true)
        openCells -= cells.toSet()
    }

    /** Draws cells from their top down to where the page is filled now. With [isEnd], nothing of them is left after this. */
    private fun drawCells(cells: List<OpenCell>, isEnd: Boolean) = area.draw { canvas ->
        cells.forEach { drawBackgroundAndContent(canvas, it, isEnd) }
        // Borders come last, because the background of the next cell would cover half of them.
        cells.forEach { drawBorders(canvas, it) }
    }

    private fun drawBackgroundAndContent(canvas: Canvas, open: OpenCell, isEnd: Boolean) {
        val cell = open.cell
        val bottom = area.usedHeight
        cell.background?.let {
            paint.color = it
            canvas.drawRect(open.left.toFloat(), open.top.toFloat(), open.right.toFloat(), bottom.toFloat(), paint)
        }

        val room = bottom - open.top - cell.margins.top - cell.margins.bottom
        val start = open.drawnHeight
        val end = if (isEnd) open.content.height else open.content.findBreak(start, room, force = open.top == pageTop)
        val shift = if (isEnd && start == 0) {
            when (cell.verticalAlignment) {
                VerticalAlignment.TOP -> 0
                VerticalAlignment.CENTER -> (room - end) / 2
                VerticalAlignment.BOTTOM -> room - end
            }.coerceAtLeast(0)
        } else {
            0
        }
        canvas.save()
        canvas.translate((open.left + cell.margins.left).toFloat(), (open.top + cell.margins.top + shift).toFloat())
        open.content.draw(canvas, start, end)
        canvas.restore()
        open.drawnHeight = end
    }

    private fun drawBorders(canvas: Canvas, open: OpenCell) {
        val left = open.left.toFloat()
        val top = open.top.toFloat()
        val right = open.right.toFloat()
        val bottom = area.usedHeight.toFloat()
        val borders = open.cell.borders
        drawLine(canvas, borders.left, left, top, left, bottom)
        drawLine(canvas, borders.right, right, top, right, bottom)
        drawLine(canvas, borders.top, left, top, right, top)
        drawLine(canvas, borders.bottom, left, bottom, right, bottom)
    }

    private fun drawLine(canvas: Canvas, border: Border?, startX: Float, startY: Float, endX: Float, endY: Float) {
        if (border == null) return
        paint.color = border.color
        paint.strokeWidth = border.width.toFloat()
        canvas.drawLine(startX, startY, endX, endY, paint)
    }

    /** The height of the repeated header rows, or 0 if they aren't repeated. */
    private fun headerHeight(repeatHeader: Boolean): Int = if (repeatHeader) repeatedHeaderHeight else 0

    private val repeatedHeaderHeight by lazy {
        if (headerRows.isEmpty()) return@lazy 0
        val measured = PictureArea(columnEdges.last())
        TableWriter(table.copy(rows = headerRows), measured, columnEdges.last(), paragraphLayout).draw {}
        measured.finish()
        // A very high header would leave no room for the rows themselves.
        measured.usedHeight.takeIf { it <= area.contentHeight / 3 } ?: 0
    }

    /** [top] is where the cell starts on this page, and [drawnHeight] how much of it is on earlier pages. */
    private class OpenCell(val cell: DocxCell, val left: Int, val right: Int, val content: CellContent, var top: Int) {
        var rowsLeft = cell.rowSpan
        var drawnHeight = 0

        val remainingHeight: Int get() = content.height - drawnHeight + cell.margins.top + cell.margins.bottom
    }

    private companion object {
        const val MIN_CONTENT_WIDTH = 100

        /** Square ends close the corners between two lines. */
        val paint = Paint().apply { strokeCap = Paint.Cap.SQUARE }
    }
}
