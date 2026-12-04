package com.aichsoft.docx_pdf_converter.pdf

import android.content.res.AssetManager
import android.graphics.Typeface
import com.aichsoft.docx_pdf_converter.document.TextFormat

/**
 * Finds a font for text.
 *
 * A .docx names its fonts but doesn't contain them, and Microsoft's fonts may not be shipped with an app.
 * The free fonts in assets/fonts have letters of the same width, so lines break where they do in Word.
 */
internal class FontLibrary(private val assets: AssetManager) {
    private val typefaces = mutableMapOf<String, Typeface>()

    fun typefaceFor(format: TextFormat): Typeface {
        val style = when {
            format.bold && format.italic -> Typeface.BOLD_ITALIC
            format.bold -> Typeface.BOLD
            format.italic -> Typeface.ITALIC
            else -> Typeface.NORMAL
        }
        val family = FAMILIES[format.font.lowercase()] ?: return Typeface.create(Typeface.DEFAULT, style)
        val file = "fonts/$family-${STYLE_NAMES[style]}.ttf"
        return typefaces.getOrPut(file) { Typeface.createFromAsset(assets, file) }
    }

    private companion object {
        val STYLE_NAMES = mapOf(
            Typeface.NORMAL to "Regular",
            Typeface.BOLD to "Bold",
            Typeface.ITALIC to "Italic",
            Typeface.BOLD_ITALIC to "BoldItalic",
        )

        val FAMILIES = mapOf(
            // The same letter widths.
            "calibri" to "Carlito",
            "cambria" to "Caladea",
            "arial" to "LiberationSans",
            "helvetica" to "LiberationSans",
            "times new roman" to "LiberationSerif",
            "times" to "LiberationSerif",
            "courier new" to "LiberationMono",
            "courier" to "LiberationMono",
            // Only a similar look.
            "calibri light" to "Carlito",
            "georgia" to "LiberationSerif",
            "garamond" to "LiberationSerif",
            "book antiqua" to "LiberationSerif",
            "palatino linotype" to "LiberationSerif",
            "century" to "LiberationSerif",
            "consolas" to "LiberationMono",
            "lucida console" to "LiberationMono",
        )
    }
}
