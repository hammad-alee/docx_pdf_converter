package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** Reads the value of a `jc` element. */
internal fun readAlignment(value: String?) = when (value) {
    "center" -> Alignment.CENTER
    "right", "end" -> Alignment.END
    "both", "distribute" -> Alignment.JUSTIFIED
    else -> Alignment.START
}

/** The paragraph formatting set in one place, such as a style. Null means it isn't set there. */
internal data class ParagraphProperties(
    val styleId: String? = null,
    val alignment: Alignment? = null,
    val indentLeft: Int? = null,
    val indentRight: Int? = null,
    val firstLineIndent: Int? = null,
    val spaceBefore: Int? = null,
    val spaceAfter: Int? = null,
    val lineSpacing: LineSpacing? = null,
    val contextualSpacing: Boolean? = null,
    val keepWithNext: Boolean? = null,
    val pageBreakBefore: Boolean? = null,
    /** The list the paragraph belongs to. "0" takes it out of the list of its style. */
    val listId: String? = null,
    /** 0 for the main items of the list, 1 for the items below them and so on. */
    val listLevel: Int? = null,
    /** Formatting of the invisible mark at the end of the paragraph. */
    val mark: RunProperties = RunProperties(),
    /** Set on the last paragraph of a section. */
    val section: SectionProperties? = null,
) {
    /** Fills in everything that isn't set here from [base]. */
    fun inherit(base: ParagraphProperties) = copy(
        alignment = alignment ?: base.alignment,
        indentLeft = indentLeft ?: base.indentLeft,
        indentRight = indentRight ?: base.indentRight,
        firstLineIndent = firstLineIndent ?: base.firstLineIndent,
        spaceBefore = spaceBefore ?: base.spaceBefore,
        spaceAfter = spaceAfter ?: base.spaceAfter,
        lineSpacing = lineSpacing ?: base.lineSpacing,
        contextualSpacing = contextualSpacing ?: base.contextualSpacing,
        keepWithNext = keepWithNext ?: base.keepWithNext,
        pageBreakBefore = pageBreakBefore ?: base.pageBreakBefore,
        listId = listId ?: base.listId,
        listLevel = listLevel ?: base.listLevel,
    )

    fun toFormat() = ParagraphFormat(
        alignment = alignment ?: Alignment.START,
        indentLeft = indentLeft ?: 0,
        indentRight = indentRight ?: 0,
        firstLineIndent = firstLineIndent ?: 0,
        spaceBefore = spaceBefore ?: 0,
        spaceAfter = spaceAfter ?: 0,
        lineSpacing = lineSpacing ?: LineSpacing.Multiple(1f),
        keepWithNext = keepWithNext ?: false,
    )

    companion object {
        /** The space Word uses for "automatic" spacing, which comes from web pages. */
        private const val AUTOMATIC_SPACE = 280

        private const val SINGLE_LINE = 240f

        /** Reads a `pPr` element. */
        fun read(parser: XmlPullParser): ParagraphProperties {
            var properties = ParagraphProperties()
            parser.forEachChild {
                properties = when (parser.name) {
                    "pStyle" -> properties.copy(styleId = parser.attribute("val"))
                    "jc" -> properties.copy(alignment = readAlignment(parser.attribute("val")))
                    "ind" -> properties.copy(
                        indentLeft = parser.twips("left") ?: parser.twips("start"),
                        indentRight = parser.twips("right") ?: parser.twips("end"),
                        firstLineIndent = parser.twips("hanging")?.let { -it } ?: parser.twips("firstLine"),
                    )
                    "spacing" -> properties.copy(
                        spaceBefore = readSpace(parser, "before"),
                        spaceAfter = readSpace(parser, "after"),
                        lineSpacing = readLineSpacing(parser),
                    )
                    "contextualSpacing" -> properties.copy(contextualSpacing = parser.isOn())
                    "keepNext" -> properties.copy(keepWithNext = parser.isOn())
                    "pageBreakBefore" -> properties.copy(pageBreakBefore = parser.isOn())
                    "numPr" -> readList(parser, properties)
                    "rPr" -> properties.copy(mark = RunProperties.read(parser))
                    "sectPr" -> properties.copy(section = SectionProperties.read(parser))
                    else -> properties
                }
            }
            return properties
        }

        private fun readList(parser: XmlPullParser, initial: ParagraphProperties): ParagraphProperties {
            var properties = initial
            parser.forEachChild {
                when (parser.name) {
                    "numId" -> properties = properties.copy(listId = parser.attribute("val"))
                    "ilvl" -> properties = properties.copy(listLevel = parser.number("val"))
                }
            }
            return properties
        }

        private fun readSpace(parser: XmlPullParser, side: String): Int? =
            if (parser.attribute("${side}Autospacing") in setOf("1", "true", "on")) {
                AUTOMATIC_SPACE
            } else {
                parser.twips(side)?.coerceAtLeast(0)
            }

        private fun readLineSpacing(parser: XmlPullParser): LineSpacing? {
            val line = parser.twips("line")?.takeIf { it > 0 } ?: return null
            return when (parser.attribute("lineRule")) {
                "exact" -> LineSpacing.Exactly(line)
                "atLeast" -> LineSpacing.AtLeast(line)
                else -> LineSpacing.Multiple(line / SINGLE_LINE)
            }
        }
    }
}
