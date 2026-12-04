package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser
import org.xmlpull.v1.XmlPullParserException
import org.xmlpull.v1.XmlPullParserFactory
import java.io.File
import java.io.IOException
import java.util.zip.ZipFile

/**
 * Reads the text of a .docx file, with its formatting.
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
        val numbering = zip.findRelatedPart(documentPart, "numbering")
            ?.let { zip.readPart(it, ListNumbering::read) }
            ?: ListNumbering.EMPTY
        val themeFonts = zip.findRelatedPart(documentPart, "theme")
            ?.let { zip.readPart(it, ThemeFonts::read) }
            ?: ThemeFonts()
        val styles = zip.findRelatedPart(documentPart, "styles")
            ?.let { part -> zip.readPart(part) { DocxStyles.read(it, numbering, themeFonts) } }
            ?: DocxStyles.EMPTY
        val pages = PageCounter()
        val imageParts = zip.readRelationships(documentPart)
            .filter { it.type == "image" && it.part != null }
            .associate { it.id to it.part!! }
        val body = zip.readPart(documentPart) { BodyReader(it, styles, numbering, pages, imageParts).read() }
            ?: throw DocxException(DocxError.INVALID_DOCUMENT)

        // No page breaks can mean a single page, or an app that doesn't store them.
        val pageCount = pages.page.takeIf { it > 1 || readSavedPageCount(zip) == 1 }
        return DocxDocument(body.blocks, pageCount, body.pageSetup)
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
    private fun ZipFile.findRelatedPart(sourcePart: String, type: String): String? =
        readRelationships(sourcePart).firstOrNull { it.type == type }?.part

    private fun ZipFile.readRelationships(sourcePart: String): List<Relationship> {
        val folder = sourcePart.substringBeforeLast('/', missingDelimiterValue = "")
        val fileName = sourcePart.substringAfterLast('/')
        val relationshipsPart = "$folder/_rels/$fileName.rels".removePrefix("/")

        return readPart(relationshipsPart) { parser ->
            val relationships = mutableListOf<Relationship>()
            parser.nextTag()
            parser.forEachChild {
                val target = parser.attribute("Target").orEmpty()
                // Targets are relative to the folder of the source part, unless they start with a slash.
                val path = if (target.startsWith("/")) target else "/$folder/$target"
                relationships += Relationship(
                    id = parser.attribute("Id").orEmpty(),
                    type = parser.attribute("Type").orEmpty().substringAfterLast('/'),
                    part = if (parser.attribute("TargetMode") == "External") null else File(path).normalize().path.trimStart('/'),
                )
            }
            relationships
        }.orEmpty()
    }

    /** A link from one part to another. [part] is null if it leads outside the document, such as to a website. */
    private class Relationship(val id: String, val type: String, val part: String?)

    /** Runs [read] on the named part, or returns null if the ZIP doesn't contain it. */
    private fun <T> ZipFile.readPart(name: String, read: (XmlPullParser) -> T): T? {
        val entry = getEntry(name) ?: return null
        return getInputStream(entry).use { stream ->
            val parser = parserFactory.newPullParser()
            parser.setInput(stream, null)
            read(parser)
        }
    }

    private companion object {
        const val PACKAGE_ROOT = ""

        val OLE_SIGNATURE = intArrayOf(0xD0, 0xCF, 0x11, 0xE0, 0xA1, 0xB1, 0x1A, 0xE1)
            .map(Int::toByte)
            .toByteArray()
    }
}
