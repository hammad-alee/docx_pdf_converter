package com.aichsoft.docx_pdf_converter.document

/** A table. [indent] moves it away from the left margin. */
data class DocxTable(
    val columnWidths: List<Int>,
    val rows: List<DocxRow>,
    val alignment: Alignment = Alignment.START,
    val indent: Int = 0,
    override val pageBreakBefore: Boolean = false,
) : DocxBlock

/** A header row is repeated at the top of every page the table continues on. */
data class DocxRow(val cells: List<DocxCell>, val minHeight: Int = 0, val isHeader: Boolean = false)

/** A cell starts at [column] and can cover several columns and rows. Only the row it starts in contains it. */
data class DocxCell(
    val blocks: List<DocxBlock>,
    val column: Int,
    val columnSpan: Int = 1,
    val rowSpan: Int = 1,
    val background: Int? = null,
    val borders: CellBorders = CellBorders(),
    val margins: CellMargins = CellMargins(),
    val verticalAlignment: VerticalAlignment = VerticalAlignment.TOP,
)

/** Null means there is no line on that side. */
data class CellBorders(
    val left: Border? = null,
    val top: Border? = null,
    val right: Border? = null,
    val bottom: Border? = null,
)

data class Border(val width: Int, val color: Int)

/** The space between the sides of a cell and its content. The default is the one Word uses. */
data class CellMargins(val left: Int = 108, val top: Int = 0, val right: Int = 108, val bottom: Int = 0)

enum class VerticalAlignment { TOP, CENTER, BOTTOM }
