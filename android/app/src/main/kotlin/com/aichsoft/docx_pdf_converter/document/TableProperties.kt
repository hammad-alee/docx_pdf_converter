package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** The formatting a table or table style sets. Null means it isn't set there. */
internal data class TableProperties(
    val styleId: String? = null,
    val alignment: Alignment? = null,
    val indent: Int? = null,
    val borders: BorderProperties = BorderProperties(),
    val margins: MarginProperties = MarginProperties(),
    /** Which special parts of the table style are used. */
    val look: TableLook = TableLook(),
) {
    /** Fills in everything that isn't set here from [base]. */
    fun inherit(base: TableProperties) = copy(
        alignment = alignment ?: base.alignment,
        indent = indent ?: base.indent,
        borders = borders.inherit(base.borders),
        margins = margins.inherit(base.margins),
    )

    companion object {
        /** Reads a `tblPr` element. */
        fun read(parser: XmlPullParser): TableProperties {
            var properties = TableProperties()
            parser.forEachChild {
                properties = when (parser.name) {
                    "tblStyle" -> properties.copy(styleId = parser.attribute("val"))
                    "jc" -> properties.copy(alignment = readAlignment(parser.attribute("val")))
                    "tblInd" -> properties.copy(indent = parser.twips("w"))
                    "tblBorders" -> properties.copy(borders = BorderProperties.read(parser))
                    "tblCellMar" -> properties.copy(margins = MarginProperties.read(parser))
                    "tblLook" -> properties.copy(look = TableLook.read(parser))
                    else -> properties
                }
            }
            return properties
        }
    }
}

internal data class TableLook(
    val firstRow: Boolean = false,
    val firstColumn: Boolean = false,
    val rowBands: Boolean = false,
) {
    companion object {
        private const val FIRST_ROW = 0x0020
        private const val FIRST_COLUMN = 0x0080
        private const val NO_ROW_BANDS = 0x0200

        /** Newer files have an attribute for each option, older ones a single number with a bit for each. */
        fun read(parser: XmlPullParser): TableLook {
            val bits = parser.attribute("val")?.toIntOrNull(radix = 16) ?: NO_ROW_BANDS
            fun option(name: String, bit: Int) =
                parser.attribute(name)?.let(::isOnValue) ?: (bits and bit != 0)
            return TableLook(
                firstRow = option("firstRow", FIRST_ROW),
                firstColumn = option("firstColumn", FIRST_COLUMN),
                rowBands = !option("noHBand", NO_ROW_BANDS),
            )
        }
    }
}

/** The formatting a cell or table style sets. Null means it isn't set there. */
internal data class CellProperties(
    val columnSpan: Int = 1,
    val merge: Merge = Merge.NONE,
    val background: Int? = null,
    val borders: BorderProperties = BorderProperties(),
    val margins: MarginProperties = MarginProperties(),
    val verticalAlignment: VerticalAlignment? = null,
) {
    /** How a cell takes part in a group of cells that are merged from top to bottom. */
    enum class Merge { NONE, START, CONTINUE }

    /** Fills in everything that isn't set here from [base]. */
    fun inherit(base: CellProperties) = copy(
        background = background ?: base.background,
        borders = borders.inherit(base.borders),
        margins = margins.inherit(base.margins),
        verticalAlignment = verticalAlignment ?: base.verticalAlignment,
    )

    companion object {
        /** Reads a `tcPr` element. */
        fun read(parser: XmlPullParser): CellProperties {
            var properties = CellProperties()
            parser.forEachChild {
                properties = when (parser.name) {
                    "gridSpan" -> properties.copy(
                        columnSpan = parser.number("val")?.coerceAtLeast(1) ?: 1
                    )

                    "vMerge" -> properties.copy(
                        merge = if (parser.attribute("val") == "restart") Merge.START else Merge.CONTINUE,
                    )

                    "shd" -> properties.copy(background = parser.color("fill") ?: TRANSPARENT)
                    "tcBorders" -> properties.copy(borders = BorderProperties.read(parser))
                    "tcMar" -> properties.copy(margins = MarginProperties.read(parser))
                    "vAlign" -> properties.copy(
                        verticalAlignment = when (parser.attribute("val")) {
                            "center" -> VerticalAlignment.CENTER
                            "bottom" -> VerticalAlignment.BOTTOM
                            else -> VerticalAlignment.TOP
                        },
                    )

                    else -> properties
                }
            }
            return properties
        }
    }
}

/** The lines around a table or cell, and those between its cells. A width of 0 means "no line here". */
internal data class BorderProperties(
    val left: Border? = null,
    val top: Border? = null,
    val right: Border? = null,
    val bottom: Border? = null,
    val insideHorizontal: Border? = null,
    val insideVertical: Border? = null,
) {
    fun inherit(base: BorderProperties) = BorderProperties(
        left = left ?: base.left,
        top = top ?: base.top,
        right = right ?: base.right,
        bottom = bottom ?: base.bottom,
        insideHorizontal = insideHorizontal ?: base.insideHorizontal,
        insideVertical = insideVertical ?: base.insideVertical,
    )

    companion object {
        /** Border widths are in 1/8 of a point. */
        private const val TWIPS_PER_WIDTH_UNIT = 2.5f

        private const val THINNEST = 5

        /** Reads a `tblBorders` or `tcBorders` element. */
        fun read(parser: XmlPullParser): BorderProperties {
            var borders = BorderProperties()
            parser.forEachChild {
                borders = when (parser.name) {
                    "left", "start" -> borders.copy(left = readBorder(parser))
                    "top" -> borders.copy(top = readBorder(parser))
                    "right", "end" -> borders.copy(right = readBorder(parser))
                    "bottom" -> borders.copy(bottom = readBorder(parser))
                    "insideH" -> borders.copy(insideHorizontal = readBorder(parser))
                    "insideV" -> borders.copy(insideVertical = readBorder(parser))
                    else -> borders
                }
            }
            return borders
        }

        /** Dashed, double and other special lines are drawn as normal lines. */
        private fun readBorder(parser: XmlPullParser): Border {
            if (parser.attribute("val") in setOf("nil", "none")) return Border(
                width = 0,
                color = BLACK
            )
            val width = (parser.number("sz") ?: 0) * TWIPS_PER_WIDTH_UNIT
            return Border(width.toInt().coerceAtLeast(THINNEST), parser.color("color") ?: BLACK)
        }
    }
}

internal data class MarginProperties(
    val left: Int? = null,
    val top: Int? = null,
    val right: Int? = null,
    val bottom: Int? = null,
) {
    fun inherit(base: MarginProperties) =
        MarginProperties(
            left ?: base.left,
            top ?: base.top,
            right ?: base.right,
            bottom ?: base.bottom
        )

    fun toMargins(): CellMargins {
        val default = CellMargins()
        return CellMargins(
            left = left ?: default.left,
            top = top ?: default.top,
            right = right ?: default.right,
            bottom = bottom ?: default.bottom,
        )
    }

    companion object {
        /** Reads a `tblCellMar` or `tcMar` element. */
        fun read(parser: XmlPullParser): MarginProperties {
            var margins = MarginProperties()
            parser.forEachChild {
                val width = parser.twips("w")?.coerceAtLeast(0)
                margins = when (parser.name) {
                    "left", "start" -> margins.copy(left = width)
                    "top" -> margins.copy(top = width)
                    "right", "end" -> margins.copy(right = width)
                    "bottom" -> margins.copy(bottom = width)
                    else -> margins
                }
            }
            return margins
        }
    }
}
