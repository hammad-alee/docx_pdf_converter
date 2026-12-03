package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Paint
import android.graphics.Typeface
import android.text.Layout
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.StaticLayout
import android.text.TextPaint
import android.text.style.StyleSpan
import com.aichsoft.docx_pdf_converter.document.DocxParagraph

/** Breaks paragraphs into lines of at most [width] points. */
internal class ParagraphLayout(private val width: Int) {
    private val bodyPaint = textPaint(BODY_SIZE)
    private val headingPaints = HEADING_SIZES.map(::textPaint)

    fun create(paragraph: DocxParagraph): Layout {
        val text = SpannableStringBuilder()
        paragraph.runs.forEach { run ->
            val style = when {
                run.bold && run.italic -> Typeface.BOLD_ITALIC
                run.bold -> Typeface.BOLD
                run.italic -> Typeface.ITALIC
                else -> Typeface.NORMAL
            }
            text.append(run.text, StyleSpan(style), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }

        val paint = paragraph.headingLevel?.let { headingPaints[minOf(it, headingPaints.size) - 1] } ?: bodyPaint
        return StaticLayout.Builder.obtain(text, 0, text.length, paint, width)
            .setLineSpacing(0f, LINE_SPACING)
            .setIncludePad(false) // No extra space above the first line and below the last one.
            .build()
    }

    private fun textPaint(size: Float): TextPaint {
        // Without these flags, letter positions are rounded to whole pixels. A PDF pixel is a full
        // point, so the spacing between letters would look uneven.
        val paint = TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG or Paint.LINEAR_TEXT_FLAG)
        paint.textSize = size
        // Draws "ffi" as three letters instead of one joined symbol, so searching the PDF for "office" works.
        paint.fontFeatureSettings = "'liga' 0"
        return paint
    }

    /** Sizes are in points, as in Word. */
    private companion object {
        const val BODY_SIZE = 11f
        const val LINE_SPACING = 1.1f

        /** Sizes of heading 1, 2 and 3. Deeper headings use the last one. */
        val HEADING_SIZES = listOf(16f, 13f, 12f)
    }
}
