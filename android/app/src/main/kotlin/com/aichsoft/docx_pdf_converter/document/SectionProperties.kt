package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** The page setup of a part of the document, and whether that part starts on a new page. */
internal data class SectionProperties(val pageSetup: PageSetup, val startsNewPage: Boolean) {
    companion object {
        /** Damaged margins could leave no room for text, so at least one inch is kept. */
        private const val MIN_CONTENT_SIZE = 1440

        /** Reads a `sectPr` element. */
        fun read(parser: XmlPullParser): SectionProperties {
            var setup = PageSetup()
            var startsNewPage = true
            parser.forEachChild {
                when (parser.name) {
                    "pgSz" -> setup = setup.copy(
                        width = parser.twips("w") ?: setup.width,
                        height = parser.twips("h") ?: setup.height,
                    )
                    "pgMar" -> setup = setup.copy(
                        // A negative margin means the header may overlap the text.
                        marginTop = parser.twips("top")?.let(Math::abs) ?: setup.marginTop,
                        marginBottom = parser.twips("bottom")?.let(Math::abs) ?: setup.marginBottom,
                        // The gutter is extra space for binding the pages.
                        marginLeft = (parser.twips("left") ?: setup.marginLeft) + (parser.twips("gutter") ?: 0),
                        marginRight = parser.twips("right") ?: setup.marginRight,
                    )
                    "type" -> startsNewPage = parser.attribute("val") !in setOf("continuous", "nextColumn")
                }
            }
            val isUsable = setup.contentWidth >= MIN_CONTENT_SIZE && setup.contentHeight >= MIN_CONTENT_SIZE
            return SectionProperties(if (isUsable) setup else PageSetup(), startsNewPage)
        }
    }
}
