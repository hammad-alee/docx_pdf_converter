package com.aichsoft.docx_pdf_converter.document

/**
 * Follows the page breaks that Word stored when it last saved the document.
 *
 * A .docx has no fixed pages: Word lays them out each time it opens the file. It does leave a
 * `lastRenderedPageBreak` marker wherever a page started, which is what this counts.
 */
internal class PageCounter {
    var page = 1
        private set

    private var rowDepth = 0
    private var rowStartPage = 1
    private var breaksInCell = 0

    fun onPageBreak() {
        if (rowDepth == 0) {
            page++
        } else {
            // Cells of a row sit side by side, so when a row is split each cell has its own marker
            // for the same page break.
            breaksInCell++
            page = maxOf(page, rowStartPage + breaksInCell)
        }
    }

    fun onRowStart() {
        if (rowDepth++ == 0) rowStartPage = page
    }

    fun onCellStart() {
        if (rowDepth == 1) breaksInCell = 0
    }

    fun onRowEnd() {
        rowDepth--
    }
}
