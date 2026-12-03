package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** The fonts of the document's theme. Styles can refer to these instead of naming a font. */
internal class ThemeFonts(private val heading: String? = null, private val body: String? = null) {
    /** Returns the name of [font], which can also be [HEADING] or [BODY]. */
    fun resolve(font: String?): String? = when (font) {
        HEADING -> heading
        BODY -> body
        else -> font
    }

    companion object {
        const val HEADING = "+heading"
        const val BODY = "+body"

        /** Reads word/theme/theme1.xml. */
        fun read(parser: XmlPullParser): ThemeFonts {
            var heading: String? = null
            var body: String? = null
            while (parser.next() != XmlPullParser.END_DOCUMENT) {
                if (parser.eventType != XmlPullParser.START_TAG) continue
                when (parser.name) {
                    "majorFont" -> heading = readLatinFont(parser)
                    "minorFont" -> body = readLatinFont(parser)
                }
            }
            return ThemeFonts(heading, body)
        }

        private fun readLatinFont(parser: XmlPullParser): String? {
            var font: String? = null
            parser.forEachChild { if (parser.name == "latin") font = parser.attribute("typeface") }
            return font
        }
    }
}
