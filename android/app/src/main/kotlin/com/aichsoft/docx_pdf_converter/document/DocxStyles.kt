package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** The named styles of a document, such as "Heading 1" or "Strong". */
internal class DocxStyles private constructor(
    private val styles: Map<String, Style>,
    private val defaultParagraphStyleId: String?,
    private val defaultTableStyleId: String?,
    private val defaults: Style,
    private val themeFonts: ThemeFonts,
) {
    private val resolvedStyles = mutableMapOf<String?, Style>()

    /**
     * The complete formatting of a paragraph style, including the document's defaults.
     * In a table, what the paragraph style doesn't set comes from the [tableStyle].
     */
    fun paragraphStyle(styleId: String?, tableStyle: Style?): Style {
        val style = resolve(if (styleId in styles) styleId else defaultParagraphStyleId)
        return (if (tableStyle == null) style else style.inherit(tableStyle)).inherit(defaults)
    }

    /** The formatting a character style adds to that of its paragraph. */
    fun characterStyle(styleId: String?): Style = resolve(styleId)

    fun fontName(font: String?): String? = themeFonts.resolve(font)

    fun tableStyle(styleId: String?): Style = resolve(if (styleId in styles) styleId else defaultTableStyleId)

    /** A style inherits everything it doesn't set from the style it is based on. */
    private fun resolve(styleId: String?): Style = resolvedStyles.getOrPut(styleId) {
        generateSequence(styles[styleId]) { styles[it.basedOn] }
            .take(styles.size) // Stops if damaged styles are based on each other.
            .fold(Style()) { resolved, style -> resolved.inherit(style) }
    }

    data class Style(
        val basedOn: String? = null,
        val headingLevel: Int? = null,
        val paragraph: ParagraphProperties = ParagraphProperties(),
        val run: RunProperties = RunProperties(),
        val table: TableProperties = TableProperties(),
        val cell: CellProperties = CellProperties(),
        /** Extra formatting for parts of a table, such as "firstRow". */
        val tableParts: Map<String, Style> = emptyMap(),
    ) {
        fun inherit(base: Style): Style = copy(
            headingLevel = headingLevel ?: base.headingLevel,
            paragraph = paragraph.inherit(base.paragraph),
            run = run.inherit(base.run),
            table = table.inherit(base.table),
            cell = cell.inherit(base.cell),
            tableParts = base.tableParts + tableParts.mapValues { (name, part) ->
                base.tableParts[name]?.let { part.inherit(it) } ?: part
            },
        )
    }

    companion object {
        val EMPTY = DocxStyles(emptyMap(), null, null, Style(), ThemeFonts())

        private val HEADING_NAME = Regex("heading ([1-9])", RegexOption.IGNORE_CASE)

        fun read(parser: XmlPullParser, numbering: ListNumbering, themeFonts: ThemeFonts): DocxStyles {
            val styles = mutableMapOf<String, Style>()
            var defaultParagraphStyleId: String? = null
            var defaultTableStyleId: String? = null
            var defaults = Style()

            parser.nextTag()
            parser.forEachChild {
                when (parser.name) {
                    "docDefaults" -> parser.forEachChild {
                        // These are wrappers: <w:rPrDefault><w:rPr>, <w:pPrDefault><w:pPr>.
                        defaults = readStyle(parser, defaults)
                    }
                    "style" -> {
                        val id = parser.attribute("styleId").orEmpty()
                        if (parser.attribute("default")?.let(::isOnValue) == true) {
                            when (parser.attribute("type")) {
                                "paragraph" -> defaultParagraphStyleId = id
                                "table" -> defaultTableStyleId = id
                            }
                        }
                        val style = readStyle(parser, Style())
                        styles[id] = style.copy(paragraph = numbering.addListIndents(style.paragraph))
                    }
                }
            }
            return DocxStyles(styles, defaultParagraphStyleId, defaultTableStyleId, defaults, themeFonts)
        }

        private fun readStyle(parser: XmlPullParser, initial: Style): Style {
            var style = initial
            parser.forEachChild {
                style = when (parser.name) {
                    "name" -> style.copy(headingLevel = readHeadingLevel(parser))
                    "basedOn" -> style.copy(basedOn = parser.attribute("val"))
                    "pPr" -> style.copy(paragraph = ParagraphProperties.read(parser))
                    "rPr" -> style.copy(run = RunProperties.read(parser))
                    "tblPr" -> style.copy(table = TableProperties.read(parser))
                    "tcPr" -> style.copy(cell = CellProperties.read(parser))
                    "tblStylePr" -> {
                        val part = parser.attribute("type").orEmpty()
                        style.copy(tableParts = style.tableParts + (part to readStyle(parser, Style())))
                    }
                    else -> style
                }
            }
            return style
        }

        // Style ids are translated ("berschrift1" in German documents), but the names of built-in
        // styles are always stored in English.
        private fun readHeadingLevel(parser: XmlPullParser): Int? =
            HEADING_NAME.matchEntire(parser.attribute("val").orEmpty())?.groupValues?.get(1)?.toInt()
    }
}
