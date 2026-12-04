package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** The text formatting set in one place, such as a style or a run. Null means it isn't set there. */
internal data class RunProperties(
    val styleId: String? = null,
    val bold: Boolean? = null,
    val italic: Boolean? = null,
    val strikethrough: Boolean? = null,
    val underline: Boolean? = null,
    val color: Int? = null,
    val background: Int? = null,
    val size: Int? = null,
    /** A font name, or one of the references in [ThemeFonts]. */
    val font: String? = null,
) {
    /** Fills in everything that isn't set here from [base]. */
    fun inherit(base: RunProperties) = RunProperties(
        styleId = styleId ?: base.styleId,
        bold = bold ?: base.bold,
        italic = italic ?: base.italic,
        strikethrough = strikethrough ?: base.strikethrough,
        underline = underline ?: base.underline,
        color = color ?: base.color,
        background = background ?: base.background,
        size = size ?: base.size,
        font = font ?: base.font,
    )

    companion object {
        private val HIGHLIGHT_COLORS = mapOf(
            "black" to "000000", "white" to "FFFFFF", "red" to "FF0000", "green" to "00FF00", "blue" to "0000FF",
            "yellow" to "FFFF00", "cyan" to "00FFFF", "magenta" to "FF00FF", "darkRed" to "800000",
            "darkGreen" to "008000", "darkBlue" to "000080", "darkYellow" to "808000", "darkCyan" to "008080",
            "darkMagenta" to "800080", "darkGray" to "808080", "lightGray" to "C0C0C0",
        )

        /** Reads an `rPr` element. */
        fun read(parser: XmlPullParser): RunProperties {
            var properties = RunProperties()
            parser.forEachChild {
                properties = when (parser.name) {
                    "rStyle" -> properties.copy(styleId = parser.attribute("val"))
                    "b" -> properties.copy(bold = parser.isOn())
                    "i" -> properties.copy(italic = parser.isOn())
                    "strike" -> properties.copy(strikethrough = parser.isOn())
                    "u" -> properties.copy(underline = parser.attribute("val") != "none")
                    "color" -> properties.copy(color = parser.color("val") ?: BLACK)
                    "highlight" -> properties.copy(
                        background = HIGHLIGHT_COLORS[parser.attribute("val")]?.let(::parseColor) ?: TRANSPARENT,
                    )
                    // Shading is a second way to color the background. Word draws a highlight on top of it.
                    "shd" -> properties.copy(
                        background = properties.background ?: parser.color("fill") ?: TRANSPARENT,
                    )
                    "rFonts" -> properties.copy(font = readFont(parser))
                    "sz" -> properties.copy(size = parser.halfPoints())
                    else -> properties
                }
            }
            return properties
        }

        /** A font from the theme wins from a font name. */
        private fun readFont(parser: XmlPullParser): String? {
            val themeFont = parser.attribute("asciiTheme") ?: return parser.attribute("ascii")
            return if (themeFont.startsWith("major")) ThemeFonts.HEADING else ThemeFonts.BODY
        }

        private fun XmlPullParser.halfPoints(): Int? =
            attribute("val")?.toFloatOrNull()?.takeIf { it > 0 }?.let { (it * TWIPS_PER_HALF_POINT).toInt() }

        private const val TWIPS_PER_HALF_POINT = 10
    }
}
