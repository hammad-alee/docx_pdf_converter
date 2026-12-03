package com.aichsoft.docx_pdf_converter.document

import org.xmlpull.v1.XmlPullParser

/** Looks an attribute up by local name, because its namespace differs between docx variants. */
internal fun XmlPullParser.attribute(name: String): String? =
    (0 until attributeCount).firstOrNull { getAttributeName(it) == name }?.let(::getAttributeValue)

/** Reads an on/off setting such as `<w:b/>` or `<w:b w:val="0"/>`. Without a value it means on. */
internal fun XmlPullParser.isOn(): Boolean = attribute("val")?.let(::isOnValue) ?: true

internal fun isOnValue(value: String): Boolean = value !in setOf("0", "false", "off")

internal fun XmlPullParser.number(name: String): Int? = attribute(name)?.toIntOrNull()

/** Reads a color such as "FF0000". Returns null for "auto", which leaves the choice to Word. */
internal fun XmlPullParser.color(name: String): Int? = attribute(name)?.let(::parseColor)

internal fun parseColor(hex: String): Int? =
    hex.takeIf { it.length == 6 }?.toIntOrNull(radix = 16)?.let { it or BLACK }

/** Reads a distance. Some apps write fractions, although the unit is already small. */
internal fun XmlPullParser.twips(name: String): Int? = attribute(name)?.toFloatOrNull()?.toInt()

/**
 * Runs [action] on the start tag of each direct child of the current element.
 * Whatever [action] doesn't read of a child is skipped.
 */
internal inline fun XmlPullParser.forEachChild(action: () -> Unit) {
    val parentDepth = depth
    while (next() != XmlPullParser.END_DOCUMENT) {
        if (eventType == XmlPullParser.END_TAG && depth == parentDepth) return
        if (eventType != XmlPullParser.START_TAG) continue
        action()
        if (eventType == XmlPullParser.START_TAG) skipElement()
    }
}

internal fun XmlPullParser.skipElement() {
    val startDepth = depth
    while (next() != XmlPullParser.END_TAG || depth > startDepth) {
        if (eventType == XmlPullParser.END_DOCUMENT) return
    }
}
