package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/**
 * Creates the labels of list items, such as "•" or "2.1".
 *
 * Word doesn't store these labels. It only stores which list a paragraph belongs to, so the items have
 * to be counted in reading order.
 */
internal class ListNumbering private constructor(private val lists: Map<String, WordList>) {
    /** The last number used for each level, for each [WordList.templateId]. */
    private val counts = mutableMapOf<String, MutableMap<Int, Int>>()
    private val startedLists = mutableSetOf<String>()

    fun levelOf(paragraph: ParagraphProperties): Level? =
        lists[paragraph.listId]?.levels?.get(paragraph.listLevel ?: 0)

    /** A list decides the indents of its items, unless they are set in the same place as the list itself. */
    fun addListIndents(paragraph: ParagraphProperties): ParagraphProperties =
        levelOf(paragraph)?.let { paragraph.inherit(it.paragraph) } ?: paragraph

    /** Counts [paragraph] as the next item of its list and returns its label, or null if it has none. */
    fun nextLabel(paragraph: ParagraphProperties): String? {
        val list = lists[paragraph.listId] ?: return null
        val level = levelOf(paragraph) ?: return null
        val levelIndex = paragraph.listLevel ?: 0

        val numbers = counts.getOrPut(list.templateId) { mutableMapOf() }
        if (startedLists.add(paragraph.listId.orEmpty())) numbers.keys.removeAll(list.restartedLevels)
        numbers[levelIndex] = numbers[levelIndex]?.plus(1) ?: level.start
        numbers.keys.removeAll { it > levelIndex } // The levels below start again under each item.

        // "%1.%2" stands for the numbers of the first and second level.
        val label = PLACEHOLDER.replace(level.text) { match ->
            val index = match.groupValues[1].toInt() - 1
            val source = list.levels[index] ?: return@replace ""
            formatNumber(numbers[index] ?: source.start, if (level.usesDigitsOnly) "decimal" else source.numberFormat)
        }
        return label.ifEmpty { null }
    }

    /**
     * Lists made from the same template continue each other's numbers, except for the [restartedLevels].
     */
    private class WordList(val templateId: String, val levels: Map<Int, Level>, val restartedLevels: Set<Int>)

    /** How the items of one level of a list look. */
    data class Level(
        val start: Int = 1,
        val numberFormat: String = "decimal",
        val text: String = "",
        val usesDigitsOnly: Boolean = false,
        val alignment: Alignment = Alignment.START,
        val separator: LabelSeparator = LabelSeparator.TAB,
        val paragraph: ParagraphProperties = ParagraphProperties(),
        val run: RunProperties = RunProperties(),
    )

    companion object {
        val EMPTY = ListNumbering(emptyMap())

        private val PLACEHOLDER = Regex("%([1-9])")

        /** Reads word/numbering.xml. */
        fun read(parser: XmlPullParser): ListNumbering {
            val templates = mutableMapOf<String, Template>()
            val lists = mutableMapOf<String, WordList>()
            parser.nextTag()
            parser.forEachChild {
                when (parser.name) {
                    "abstractNum" -> templates[parser.attribute("abstractNumId").orEmpty()] = Template().apply { read(parser) }
                    // Word always writes the templates before the lists that use them.
                    "num" -> lists[parser.attribute("numId").orEmpty()] = readList(parser, templates)
                }
            }
            return ListNumbering(lists)
        }

        private fun readList(parser: XmlPullParser, templates: Map<String, Template>): WordList {
            var templateId = ""
            val levels = mutableMapOf<Int, Level>()
            val restartedLevels = mutableSetOf<Int>()
            parser.forEachChild {
                when (parser.name) {
                    "abstractNumId" -> {
                        templateId = parser.attribute("val").orEmpty()
                        levels += templates.levelsOf(templateId)
                    }
                    "lvlOverride" -> {
                        val index = parser.number("ilvl") ?: 0
                        var start: Int? = null
                        parser.forEachChild {
                            when (parser.name) {
                                "startOverride" -> start = parser.number("val")
                                "lvl" -> levels[index] = readLevel(parser)
                            }
                        }
                        start?.let {
                            levels[index] = (levels[index] ?: Level()).copy(start = it)
                            restartedLevels += index
                        }
                    }
                }
            }
            return WordList(templateId, levels, restartedLevels)
        }

        /** A template can be empty and refer to a list style, whose levels are in another template. */
        private fun Map<String, Template>.levelsOf(id: String): Map<Int, Level> {
            val template = get(id) ?: return emptyMap()
            val source = template.usedListStyle?.let { style -> values.firstOrNull { it.definedListStyle == style } }
            return (source ?: template).levels
        }

        private fun readLevel(parser: XmlPullParser): Level {
            var level = Level()
            parser.forEachChild {
                level = when (parser.name) {
                    "start" -> level.copy(start = parser.number("val") ?: level.start)
                    "numFmt" -> level.copy(numberFormat = parser.attribute("val").orEmpty())
                    "lvlText" -> level.copy(text = replaceSymbols(parser.attribute("val").orEmpty()))
                    "isLgl" -> level.copy(usesDigitsOnly = parser.isOn())
                    "lvlJc" -> level.copy(alignment = readAlignment(parser.attribute("val")))
                    "suff" -> level.copy(
                        separator = when (parser.attribute("val")) {
                            "space" -> LabelSeparator.SPACE
                            "nothing" -> LabelSeparator.NOTHING
                            else -> LabelSeparator.TAB
                        },
                    )
                    "pPr" -> level.copy(paragraph = ParagraphProperties.read(parser))
                    "rPr" -> level.copy(run = RunProperties.read(parser))
                    else -> level
                }
            }
            return level
        }
    }

    private class Template {
        val levels = mutableMapOf<Int, Level>()
        var definedListStyle: String? = null
        var usedListStyle: String? = null

        /** Reads an `abstractNum` element. */
        fun read(parser: XmlPullParser) = parser.forEachChild {
            when (parser.name) {
                "lvl" -> levels[parser.number("ilvl") ?: 0] = readLevel(parser)
                "styleLink" -> definedListStyle = parser.attribute("val")
                "numStyleLink" -> usedListStyle = parser.attribute("val")
            }
        }
    }
}
