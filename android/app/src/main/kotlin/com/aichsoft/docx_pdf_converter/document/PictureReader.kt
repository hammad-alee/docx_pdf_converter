package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** Reads pictures. [imageParts] has the file in the .docx for each relationship id. */
internal class PictureReader(
    private val parser: XmlPullParser,
    private val imageParts: Map<String, String>,
) {
    /** Reads a `pic` element. Returns null if the picture isn't stored in the document. */
    fun read(): DocxImage? {
        var part: String? = null
        var crop = Crop()
        var width = 0
        var height = 0
        parser.forEachChild {
            when (parser.name) {
                "blipFill" -> parser.forEachChild {
                    when (parser.name) {
                        "blip" -> part = imageParts[parser.attribute("embed")]
                        "srcRect" -> crop =
                            Crop(fraction("l"), fraction("t"), fraction("r"), fraction("b"))
                    }
                }

                "spPr" -> parser.forEachChild {
                    if (parser.name == "xfrm") {
                        parser.forEachChild {
                            if (parser.name == "ext") {
                                width = emuToTwips("cx")
                                height = emuToTwips("cy")
                            }
                        }
                    }
                }
            }
        }
        val imagePart = part ?: return null
        if (width <= 0 || height <= 0) return null
        // Damaged values could cut off everything.
        val isUsable = crop.left + crop.right < 1 && crop.top + crop.bottom < 1
        return DocxImage(imagePart, width, height, if (isUsable) crop else Crop())
    }

    private fun fraction(name: String): Float =
        ((parser.number(name) ?: 0) / THOUSANDTHS_OF_A_PERCENT).coerceIn(0f, 1f)

    /** Pictures are measured in EMU, of which there are 635 in a twip. */
    private fun emuToTwips(name: String): Int =
        ((parser.attribute(name)?.toLongOrNull() ?: 0) / 635).toInt()

    private companion object {
        const val THOUSANDTHS_OF_A_PERCENT = 100_000f
    }
}
