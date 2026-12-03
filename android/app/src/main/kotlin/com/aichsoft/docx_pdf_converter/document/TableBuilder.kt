package com.aichsoft.docx_pdf_converter.document

/** Collects one table while its XML is being read. */
internal class TableBuilder(private val styles: DocxStyles, private val pageBreakBefore: Boolean) {
    var properties = TableProperties()
    var columnWidths = emptyList<Int>()

    private val rows = mutableListOf<Row>()
    private val style by lazy { styles.tableStyle(properties.styleId) }

    val currentRow: Row? get() = rows.lastOrNull()
    val currentCell: Cell? get() = currentRow?.cells?.lastOrNull()

    fun startRow() {
        rows += Row()
    }

    fun startCell() {
        val row = currentRow ?: return
        val column = row.cells.lastOrNull()?.let { it.column + it.properties.columnSpan }
            ?: row.skippedColumns
        val parts = styleParts(rows.lastIndex, column)
        row.cells += Cell(
            column,
            parts,
            parts.fold(DocxStyles.Style()) { merged, part -> merged.inherit(part) }.inherit(style)
        )
    }

    /** The special parts of the table style that this cell belongs to. The first one is the most important. */
    private fun styleParts(row: Int, column: Int): List<DocxStyles.Style> {
        val look = properties.look
        val names = buildList {
            if (look.firstRow && row == 0) add("firstRow")
            if (look.firstColumn && column == 0) add("firstCol")
            if (look.rowBands) {
                val band = if (look.firstRow) row - 1 else row
                if (band >= 0) add(if (band % 2 == 0) "band1Horz" else "band2Horz")
            }
        }
        return names.mapNotNull { style.tableParts[it] }
    }

    fun build(): DocxTable {
        val table = properties.inherit(style.table)
        val columnCount = rows.maxOfOrNull { row ->
            row.cells.maxOfOrNull { it.column + it.properties.columnSpan } ?: 0
        } ?: 0
        return DocxTable(
            columnWidths = usableColumnWidths(columnCount),
            rows = rows.mapIndexed { index, row ->
                DocxRow(
                    cells = row.cells.filterNot { isCoveredFromAbove(index, it) }
                        .map { buildCell(index, it, table, columnCount) },
                    minHeight = row.minHeight,
                    isHeader = row.isHeader,
                )
            },
            alignment = table.alignment ?: Alignment.START,
            indent = table.indent ?: 0,
            pageBreakBefore = pageBreakBefore,
        )
    }

    /** Some apps leave out the column widths or write zeros. Then all columns become equally wide. */
    private fun usableColumnWidths(columnCount: Int): List<Int> =
        columnWidths.takeIf { it.size >= columnCount && it.all { width -> width > 0 } } ?: List(
            columnCount
        ) { EQUAL_WIDTH }

    private fun buildCell(
        rowIndex: Int,
        cell: Cell,
        table: TableProperties,
        columnCount: Int,
    ): DocxCell {
        val formatted = cell.properties.inherit(cell.style.cell)
        val rowSpan = 1 + (rowIndex + 1..rows.lastIndex)
            .takeWhile { row ->
                cell.properties.merge == CellProperties.Merge.START && continuesMerge(
                    row,
                    cell.column
                )
            }
            .size
        val isFirstRow = rowIndex == 0
        val isLastRow = rowIndex + rowSpan == rows.size
        val isFirstColumn = cell.column == 0
        val isLastColumn = cell.column + cell.properties.columnSpan >= columnCount

        // The cell itself decides first, then the parts of the table style, and the table as a whole last.
        // A part such as the first row has edges of its own, which can be inside the table.
        fun border(
            isTableEdge: Boolean,
            isPartEdge: Boolean,
            edge: (BorderProperties) -> Border?,
            inside: (BorderProperties) -> Border?,
        ): Border? {
            val border = edge(cell.properties.borders)
                ?: cell.styleParts.firstNotNullOfOrNull { part ->
                    (if (isPartEdge) edge else inside)(
                        part.cell.borders
                    )
                }
                ?: (if (isTableEdge) edge else inside)(table.borders)
            return border?.takeIf { it.width > 0 }
        }

        return DocxCell(
            blocks = cell.blocks.toList(),
            column = cell.column,
            columnSpan = cell.properties.columnSpan,
            rowSpan = rowSpan,
            background = formatted.background?.takeIf { it != TRANSPARENT },
            borders = CellBorders(
                left = border(isFirstColumn, isFirstColumn, { it.left }, { it.insideVertical }),
                top = border(isFirstRow, true, { it.top }, { it.insideHorizontal }),
                right = border(isLastColumn, isLastColumn, { it.right }, { it.insideVertical }),
                bottom = border(isLastRow, true, { it.bottom }, { it.insideHorizontal }),
            ),
            margins = formatted.margins.inherit(table.margins).toMargins(),
            verticalAlignment = formatted.verticalAlignment ?: VerticalAlignment.TOP,
        )
    }

    /** True if the cell only exists to continue a merged cell that started in a row above. */
    private fun isCoveredFromAbove(rowIndex: Int, cell: Cell): Boolean {
        if (cell.properties.merge != CellProperties.Merge.CONTINUE) return false
        val start =
            (rowIndex - 1 downTo 0).firstOrNull { !continuesMerge(it, cell.column) } ?: return false
        return rows[start].cells.any { it.column == cell.column && it.properties.merge == CellProperties.Merge.START }
    }

    private fun continuesMerge(rowIndex: Int, column: Int): Boolean =
        rows[rowIndex].cells.any { it.column == column && it.properties.merge == CellProperties.Merge.CONTINUE }

    class Row {
        val cells = mutableListOf<Cell>()
        var skippedColumns = 0
        var minHeight = 0
        var isHeader = false
    }

    /** [style] is the formatting the table style gives the cell, with its [styleParts] already applied. */
    class Cell(
        val column: Int,
        val styleParts: List<DocxStyles.Style>,
        val style: DocxStyles.Style,
    ) {
        var properties = CellProperties()
        val blocks = mutableListOf<DocxBlock>()
    }

    private companion object {
        /** Only the proportions matter, because a table that is too wide is made to fit the page. */
        const val EQUAL_WIDTH = 20_000
    }
}
