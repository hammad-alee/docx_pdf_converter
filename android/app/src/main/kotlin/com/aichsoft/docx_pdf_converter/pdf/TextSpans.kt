package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Paint
import android.graphics.Typeface
import android.text.Spanned
import android.text.TextPaint
import android.text.style.LineHeightSpan
import android.text.style.MetricAffectingSpan
import com.aichsoft.docx_pdf_converter.document.LineSpacing
import com.aichsoft.docx_pdf_converter.document.TextFormat

/** Applies all formatting of a run at once. */
internal class TextFormatSpan(private val format: TextFormat) : MetricAffectingSpan() {
    private val typeface = Typeface.create(
        Typeface.DEFAULT,
        when {
            format.bold && format.italic -> Typeface.BOLD_ITALIC
            format.bold -> Typeface.BOLD
            format.italic -> Typeface.ITALIC
            else -> Typeface.NORMAL
        },
    )

    /** The height of this text above and below the line it stands on. */
    val metrics: Paint.FontMetricsInt = TextPaint().also(::updateMeasureState).fontMetricsInt

    /** What affects the size of the text, and so where lines break. */
    override fun updateMeasureState(paint: TextPaint) {
        paint.typeface = typeface
        paint.textSize = format.size.toFloat()
    }

    override fun updateDrawState(paint: TextPaint) {
        updateMeasureState(paint)
        paint.color = format.color
        paint.isUnderlineText = format.underline
        paint.isStrikeThruText = format.strikethrough
        format.background?.let { paint.bgColor = it }
    }
}

/** Sets the height of each line. Extra space goes above the text, as in Word. */
internal class LineSpacingSpan(private val spacing: LineSpacing) : LineHeightSpan {
    override fun chooseHeight(
        text: CharSequence,
        start: Int,
        end: Int,
        spanStart: Int,
        lineTop: Int,
        metrics: Paint.FontMetricsInt,
    ) {
        // The given metrics can't be used to find the normal height: they still contain the change
        // that was made for the previous line.
        val fonts = (text as Spanned).getSpans(start, end, TextFormatSpan::class.java).map { it.metrics }
        val imageHeight = text.getSpans(start, end, ImageSpan::class.java).maxOfOrNull { it.height } ?: 0
        val descent = fonts.maxOfOrNull { it.descent } ?: 0
        val normalHeight = descent - (fonts.minOfOrNull { it.ascent } ?: 0)
        val height = when (spacing) {
            is LineSpacing.Multiple -> (normalHeight * spacing.factor).toInt()
            is LineSpacing.Exactly -> spacing.height
            is LineSpacing.AtLeast -> maxOf(normalHeight, spacing.height)
        }
        metrics.ascent = minOf(descent - height, -imageHeight)
        metrics.descent = descent
        metrics.top = metrics.ascent
        metrics.bottom = descent
    }
}
