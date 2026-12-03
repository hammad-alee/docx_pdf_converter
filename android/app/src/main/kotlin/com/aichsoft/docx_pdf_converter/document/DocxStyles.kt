package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** The named styles of a document, such as "Heading 1" or "Strong". */
class DocxStyles private constructor(private val styles: Map<String, Style>) {

    fun headingLevel(styleId: String?): Int? = findProperty(styleId) { it.headingLevel }

    fun isBold(styleId: String?): Boolean = findProperty(styleId) { it.bold } ?: false

    fun isItalic(styleId: String?): Boolean = findProperty(styleId) { it.italic } ?: false

    fun hasPageBreakBefore(styleId: String?): Boolean = findProperty(styleId) { it.pageBreakBefore } ?: false

    /** A style inherits every property it doesn't set from the style it is based on. */
    private fun <T : Any> findProperty(styleId: String?, property: (Style) -> T?): T? =
        generateSequence(styles[styleId]) { styles[it.basedOn] }
            .take(styles.size) // Stops if damaged styles are based on each other.
            .firstNotNullOfOrNull(property)

    private class Style {
        var basedOn: String? = null
        var headingLevel: Int? = null
        var bold: Boolean? = null
        var italic: Boolean? = null
        var pageBreakBefore: Boolean? = null
    }

    companion object {
        val EMPTY = DocxStyles(emptyMap())

        private val HEADING_NAME = Regex("heading ([1-9])", RegexOption.IGNORE_CASE)

        fun read(parser: XmlPullParser): DocxStyles {
            val styles = mutableMapOf<String, Style>()
            var current: Style? = null
            while (parser.next() != XmlPullParser.END_DOCUMENT) {
                if (parser.eventType != XmlPullParser.START_TAG) continue
                when (parser.name) {
                    "style" -> current = Style().also { styles[parser.attribute("styleId").orEmpty()] = it }
                    // Style ids are translated ("berschrift1" in German documents), but the names of
                    // built-in styles are always stored in English.
                    "name" -> current?.headingLevel =
                        HEADING_NAME.matchEntire(parser.attribute("val").orEmpty())?.groupValues?.get(1)?.toInt()
                    "basedOn" -> current?.basedOn = parser.attribute("val")
                    "b" -> current?.bold = parser.isOn()
                    "i" -> current?.italic = parser.isOn()
                    "pageBreakBefore" -> current?.pageBreakBefore = parser.isOn()
                    "tblStylePr" -> parser.skipElement() // Formatting for parts of a table, such as its first row.
                }
            }
            return DocxStyles(styles)
        }
    }
}
