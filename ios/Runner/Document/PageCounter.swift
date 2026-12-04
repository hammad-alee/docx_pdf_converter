/// Follows the page breaks that Word stored when it last saved the document.
///
/// A .docx has no fixed pages: Word lays them out each time it opens the file. It does leave a
/// `lastRenderedPageBreak` marker wherever a page started, which is what this counts.
final class PageCounter {
  private(set) var page = 1
  private var rowDepth = 0
  private var rowStartPage = 1
  private var breaksInCell = 0

  func onPageBreak() {
    if rowDepth == 0 {
      page += 1
    } else {
      // Cells of a row sit side by side, so when a row is split each cell has its own marker
      // for the same page break.
      breaksInCell += 1
      page = max(page, rowStartPage + breaksInCell)
    }
  }

  func onRowStart() {
    if rowDepth == 0 { rowStartPage = page }
    rowDepth += 1
  }

  func onCellStart() {
    if rowDepth == 1 { breaksInCell = 0 }
  }

  func onRowEnd() {
    rowDepth -= 1
  }
}
