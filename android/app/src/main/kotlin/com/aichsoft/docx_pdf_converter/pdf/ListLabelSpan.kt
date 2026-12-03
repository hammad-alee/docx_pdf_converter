package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Canvas
import android.graphics.Paint
import android.text.Layout
import android.text.TextPaint
import android.text.style.LeadingMarginSpan
import com.aichsoft.docx_pdf_converter.document.Alignment
import com.aichsoft.docx_pdf_converter.document.LabelSeparator
import com.aichsoft.docx_pdf_converter.document.ListLabel

/**
 * Draws the [label] of a list item in the margin of its first line.
 *
 * The label is placed at [position]. The other lines start at [indent], and so does the text of the
 * first line if the label leaves enough room.
 */
internal class ListLabelSpan(
    private val label: ListLabel,
    format: TextFormatSpan,
    position: Int,
    private val indent: Int,
    tabWidth: Int,
) : LeadingMarginSpan {
    private val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).also(format::updateDrawState)
    private val labelWidth = paint.measureText(label.text)

    private val labelStart = when (label.alignment) {
        Alignment.END -> position - labelWidth
        Alignment.CENTER -> position - labelWidth / 2
        Alignment.START, Alignment.JUSTIFIED -> position.toFloat()
    }

    /** Where the text of the first line starts. */
    val firstLineStart: Int = (labelStart + labelWidth).toInt().coerceAtLeast(0).let { labelEnd ->
        when (label.separator) {
            LabelSeparator.NOTHING -> labelEnd
            LabelSeparator.SPACE -> labelEnd + paint.measureText(" ").toInt()
            LabelSeparator.TAB -> if (labelEnd < indent) indent else (labelEnd / tabWidth + 1) * tabWidth
        }
    }

    override fun getLeadingMargin(first: Boolean): Int = if (first) firstLineStart else indent

    override fun drawLeadingMargin(
        canvas: Canvas,
        paint: Paint,
        x: Int,
        direction: Int,
        top: Int,
        baseline: Int,
        bottom: Int,
        text: CharSequence,
        start: Int,
        end: Int,
        first: Boolean,
        layout: Layout,
    ) {
        if (first) canvas.drawText(label.text, x + labelStart, baseline.toFloat(), this.paint)
    }
}
