package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** Looks an attribute up by local name, because its namespace differs between docx variants. */
internal fun XmlPullParser.attribute(name: String): String? =
    (0 until attributeCount).firstOrNull { getAttributeName(it) == name }?.let(::getAttributeValue)

/** Reads an on/off setting such as `<w:b/>` or `<w:b w:val="0"/>`. Without a value it means on. */
internal fun XmlPullParser.isOn(): Boolean = attribute("val") !in setOf("0", "false", "off")

internal fun XmlPullParser.skipElement() {
    val startDepth = depth
    while (next() != XmlPullParser.END_TAG || depth > startDepth) {
        if (eventType == XmlPullParser.END_DOCUMENT) return
    }
}
