package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser
import org.xmlpull.v1.XmlPullParserException
import org.xmlpull.v1.XmlPullParserFactory
import java.io.File
import java.io.IOException
import java.net.URI
import java.util.zip.ZipFile

/**
 * Reads the text of a .docx file, with its basic formatting.
 *
 * A .docx is a ZIP of XML files ("parts"). The XML is streamed rather than loaded into memory,
 * so large documents stay cheap to read.
 */
class DocxParser {
    private val parserFactory = XmlPullParserFactory.newInstance().apply { isNamespaceAware = true }

    /** Returns the content of [file], or throws a [DocxException]. */
    fun parse(file: File): DocxDocument {
        if (!file.isFile) throw DocxException(DocxError.FILE_NOT_FOUND)

        try {
            if (isOleFile(file)) throw DocxException(DocxError.PROTECTED_OR_LEGACY)
            return ZipFile(file).use(::readDocument)
        } catch (e: IOException) {
            throw DocxException(DocxError.INVALID_DOCUMENT, e)
        } catch (e: XmlPullParserException) {
            throw DocxException(DocxError.INVALID_DOCUMENT, e)
        }
    }

    /** Password-protected documents and old .doc files are OLE containers instead of ZIPs. */
    private fun isOleFile(file: File): Boolean {
        val header = ByteArray(OLE_SIGNATURE.size)
        val bytesRead = file.inputStream().use { it.read(header) }
        return bytesRead == header.size && header.contentEquals(OLE_SIGNATURE)
    }

    private fun readDocument(zip: ZipFile): DocxDocument {
        val documentPart = zip.findRelatedPart(PACKAGE_ROOT, "officeDocument")
            ?: throw DocxException(DocxError.INVALID_DOCUMENT)
        val styles = zip.findRelatedPart(documentPart, "styles")
            ?.let { zip.readPart(it, DocxStyles::read) }
            ?: DocxStyles.EMPTY
        val pages = PageCounter()
        val paragraphs = zip.readPart(documentPart) { readParagraphs(it, styles, pages) }
            ?: throw DocxException(DocxError.INVALID_DOCUMENT)

        // No page breaks can mean a single page, or an app that doesn't store them.
        val pageCount = pages.page.takeIf { it > 1 || readSavedPageCount(zip) == 1 }
        return DocxDocument(paragraphs, pageCount)
    }

    /** Reads the page count from the document's properties, where Word stores it when saving. */
    private fun readSavedPageCount(zip: ZipFile): Int? {
        val propertiesPart = zip.findRelatedPart(PACKAGE_ROOT, "extended-properties") ?: return null
        return zip.readPart(propertiesPart) { parser ->
            var pageCount: Int? = null
            while (pageCount == null && parser.next() != XmlPullParser.END_DOCUMENT) {
                if (parser.eventType == XmlPullParser.START_TAG && parser.name == "Pages") {
                    pageCount = parser.nextText().trim().toIntOrNull()
                }
            }
            pageCount
        }
    }

    /**
     * Finds the part that [sourcePart] links to with the given relationship type.
     *
     * Part names are not fixed (some apps write word/document2.xml), so they have to be looked up.
     */
    private fun ZipFile.findRelatedPart(sourcePart: String, type: String): String? {
        val folder = sourcePart.substringBeforeLast('/', missingDelimiterValue = "")
        val fileName = sourcePart.substringAfterLast('/')
        val relationshipsPart = "$folder/_rels/$fileName.rels".removePrefix("/")

        return readPart(relationshipsPart) { parser ->
            var target: String? = null
            while (target == null && parser.next() != XmlPullParser.END_DOCUMENT) {
                if (parser.eventType == XmlPullParser.START_TAG &&
                    parser.name == "Relationship" &&
                    parser.attribute("Type")?.endsWith("/$type") == true
                ) {
                    target = parser.attribute("Target")
                }
            }
            // Targets are relative to the source part, unless they start with a slash.
            target?.let { URI.create("/$sourcePart").resolve(it).path.removePrefix("/") }
        }
    }

    private fun readParagraphs(parser: XmlPullParser, styles: DocxStyles, pages: PageCounter): List<DocxParagraph> {
        parser.nextTag()
        if (parser.name != "document") throw DocxException(DocxError.INVALID_DOCUMENT)

        val paragraphs = mutableListOf<DocxParagraph>()
        // A stack, because a text box puts paragraphs inside another paragraph.
        val openParagraphs = ArrayDeque<ParagraphBuilder>()
        var pageBreakPending = false

        fun addParagraph(builder: ParagraphBuilder) {
            paragraphs += builder.build(pageBreakPending)
            pageBreakPending = false
        }

        while (parser.next() != XmlPullParser.END_DOCUMENT) {
            val current = openParagraphs.lastOrNull()
            when (parser.eventType) {
                XmlPullParser.START_TAG -> when (parser.name) {
                    "p" -> openParagraphs.addLast(ParagraphBuilder(styles, pages))
                    "pStyle" -> current?.styleId = parser.attribute("val")
                    "pageBreakBefore" -> current?.pageBreakBefore = parser.isOn()
                    "r" -> current?.startRun()
                    "rStyle" -> current?.runStyleId = parser.attribute("val")
                    "b" -> current?.bold = parser.isOn()
                    "i" -> current?.italic = parser.isOn()
                    "t" -> current?.append(parser.nextText())
                    "tab" -> current?.append("\t")
                    "br", "cr" -> when (parser.attribute("type")) {
                        null, "textWrapping" -> current?.append("\n")
                        "page" -> if (current != null) {
                            // The text after the break becomes a paragraph of its own.
                            if (current.hasText) addParagraph(current)
                            current.continueAfterPageBreak()
                            pageBreakPending = true
                        }
                    }
                    "noBreakHyphen" -> current?.append(NON_BREAKING_HYPHEN)
                    "lastRenderedPageBreak" -> pages.onPageBreak()
                    "tr" -> pages.onRowStart()
                    "tc" -> pages.onCellStart()
                    in SKIPPED_ELEMENTS -> parser.skipElement()
                }
                XmlPullParser.END_TAG -> when (parser.name) {
                    "p" -> {
                        val finished = openParagraphs.removeLast()
                        // Nothing after a page break means the break belongs to the next paragraph.
                        if (finished.hasText || !finished.followsPageBreak) addParagraph(finished)
                    }
                    "tr" -> pages.onRowEnd()
                }
            }
        }
        return paragraphs
    }

    /** Runs [read] on the named part, or returns null if the ZIP doesn't contain it. */
    private fun <T> ZipFile.readPart(name: String, read: (XmlPullParser) -> T): T? {
        val entry = getEntry(name) ?: return null
        return getInputStream(entry).use { stream ->
            val parser = parserFactory.newPullParser()
            parser.setInput(stream, null)
            read(parser)
        }
    }

    /** Collects one paragraph while its XML is being read. */
    private class ParagraphBuilder(private val styles: DocxStyles, private val pages: PageCounter) {
        var styleId: String? = null
        var pageBreakBefore: Boolean? = null
        var followsPageBreak = false
            private set

        // Formatting of the current run. Null means the run doesn't set it, so its styles decide.
        var runStyleId: String? = null
        var bold: Boolean? = null
        var italic: Boolean? = null

        private val runs = mutableListOf<DocxRun>()
        private var startPage: Int? = null

        val hasText: Boolean get() = runs.isNotEmpty()

        fun startRun() {
            runStyleId = null
            bold = null
            italic = null
        }

        fun append(text: String) {
            if (startPage == null) startPage = pages.page
            // Bold in both the paragraph's and the run's style cancels out, as it does in Word.
            val run = DocxRun(
                text,
                bold = bold ?: (styles.isBold(styleId) != styles.isBold(runStyleId)),
                italic = italic ?: (styles.isItalic(styleId) != styles.isItalic(runStyleId)),
            )
            // Word often splits a sentence into many runs with the same formatting.
            val previous = runs.lastOrNull()
            if (previous != null && previous.bold == run.bold && previous.italic == run.italic) {
                runs[runs.lastIndex] = previous.copy(text = previous.text + text)
            } else {
                runs += run
            }
        }

        fun continueAfterPageBreak() {
            followsPageBreak = true
            runs.clear()
            startPage = null
        }

        fun build(followsPendingBreak: Boolean) = DocxParagraph(
            runs = runs.toList(),
            headingLevel = styles.headingLevel(styleId),
            page = startPage ?: pages.page,
            pageBreakBefore = followsPendingBreak || (pageBreakBefore ?: styles.hasPageBreakBefore(styleId)),
        )
    }

    private companion object {
        const val PACKAGE_ROOT = ""
        const val NON_BREAKING_HYPHEN = "\u2011"

        val OLE_SIGNATURE = intArrayOf(0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1)
            .map(Int::toByte)
            .toByteArray()

        val SKIPPED_ELEMENTS = setOf(
            "tabs", // Tab stop positions, not typed tabs.
            "pPrChange", "rPrChange", // Formatting from before a tracked change.
            "moveFrom", // The old copy of text that was moved.
            "Fallback", // A second copy of a text box, for old Word versions.
        )
    }
}
