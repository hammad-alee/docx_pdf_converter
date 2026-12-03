package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Paint
import android.os.Build
import android.text.Layout
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.StaticLayout
import android.text.TextPaint
import android.text.style.LeadingMarginSpan
import android.text.style.TabStopSpan
import com.aichsoft.docx_pdf_converter.document.Alignment
import com.aichsoft.docx_pdf_converter.document.DocxImage
import com.aichsoft.docx_pdf_converter.document.DocxParagraph
import com.aichsoft.docx_pdf_converter.document.DocxRun
import com.aichsoft.docx_pdf_converter.document.ListLabel
import com.aichsoft.docx_pdf_converter.document.ParagraphFormat
import com.aichsoft.docx_pdf_converter.document.TextFormat

/** Breaks paragraphs into lines. Pictures are made to fit a page with [pageHeight] twips of room. */
internal class ParagraphLayout(
    private val pageHeight: Int,
    private val imageLoader: ImageLoader,
    private val fonts: FontLibrary,
) {
    private val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        // Draws "ffi" as three letters instead of one joined symbol, so searching the PDF for "office" works.
        fontFeatureSettings = "'liga' 0"
    }

    /** Lays out a paragraph in an area of [availableWidth], such as a page or a table cell. */
    fun create(paragraph: DocxParagraph, availableWidth: Int): Layout {
        val format = paragraph.format
        val width = (availableWidth - format.indentRight).coerceIn(minOf(MIN_WIDTH, availableWidth), availableWidth)
        val text = createText(paragraph, width)
        val builder = StaticLayout.Builder.obtain(text, 0, text.length, paint, width)
            .setAlignment(
                when (format.alignment) {
                    Alignment.START, Alignment.JUSTIFIED -> Layout.Alignment.ALIGN_NORMAL
                    Alignment.CENTER -> Layout.Alignment.ALIGN_CENTER
                    Alignment.END -> Layout.Alignment.ALIGN_OPPOSITE
                },
            )
            .setIncludePad(false) // No extra space above the first line and below the last one.
        // Android 7 can't justify text, so it stays left-aligned there.
        if (format.alignment == Alignment.JUSTIFIED && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder.setJustificationMode(Layout.JUSTIFICATION_MODE_INTER_WORD)
        }
        return builder.build()
    }

    private fun createText(paragraph: DocxParagraph, width: Int): CharSequence {
        val text = SpannableStringBuilder()
        // Android ignores formatting on empty text, so an empty paragraph gets a space to carry its height.
        val runs = paragraph.runs.ifEmpty { listOf(DocxRun(" ", paragraph.emptyLineFormat)) }
        runs.forEach { run ->
            if (run.image == null) {
                text.append(run.text, formatSpan(run.format), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            } else {
                text.append(IMAGE_CHARACTER, createImageSpan(run.image, width - paragraph.format.indentLeft), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            }
        }

        addLabelAndIndents(text, paragraph.format, paragraph.label, width)
        text.setSpan(LineSpacingSpan(paragraph.format.lineSpacing), 0, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        if ('\t' in text) addTabStops(text, width)
        return text
    }

    private fun formatSpan(format: TextFormat) = TextFormatSpan(format, fonts.typefaceFor(format))

    private fun createImageSpan(image: DocxImage, availableWidth: Int): ImageSpan {
        val maxWidth = availableWidth.coerceAtLeast(MIN_WIDTH).toFloat()
        val scale = minOf(1f, maxWidth / image.width, pageHeight.toFloat() / image.height)
        return ImageSpan(image, (image.width * scale).toInt(), (image.height * scale).toInt(), imageLoader)
    }

    private fun addLabelAndIndents(text: SpannableStringBuilder, format: ParagraphFormat, label: ListLabel?, width: Int) {
        val maxIndent = (width - MIN_WIDTH).coerceAtLeast(0)
        val left = format.indentLeft.coerceIn(0, maxIndent)
        val firstLine = (left + format.firstLineIndent).coerceIn(0, maxIndent)

        // The label of a centered item has to move along with its text, so it can't be in the margin.
        val isCentered = format.alignment == Alignment.CENTER || format.alignment == Alignment.END
        val marginLabel = label?.takeUnless { isCentered }
            ?.let { ListLabelSpan(it, formatSpan(it.format), firstLine, left, TAB_WIDTH) }
            ?.takeIf { it.firstLineStart <= maxIndent }
        if (label != null && marginLabel == null) {
            text.insert(0, "${label.text} ")
            text.setSpan(formatSpan(label.format), 0, label.text.length + 1, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
        if (left == 0 && firstLine == 0 && marginLabel == null) return

        // Android sees the text after a line break as a new paragraph, but it has no first line indent.
        val firstPartEnd = text.indexOf('\n').let { if (it == -1) text.length else it + 1 }
        val firstPartIndent = marginLabel ?: LeadingMarginSpan.Standard(firstLine, left)
        text.setSpan(firstPartIndent, 0, firstPartEnd, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        if (firstPartEnd < text.length) {
            text.setSpan(LeadingMarginSpan.Standard(left), firstPartEnd, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
    }

    private fun addTabStops(text: SpannableStringBuilder, width: Int) {
        for (position in TAB_WIDTH..width step TAB_WIDTH) {
            text.setSpan(TabStopSpan.Standard(position), 0, text.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        }
    }

    /** Sizes are in twips. */
    private companion object {
        /** Unicode's "object replacement character", which stands for something that isn't text. */
        const val IMAGE_CHARACTER = "\uFFFC"

        /** Keeps text readable if the indents of a paragraph leave hardly any room. */
        const val MIN_WIDTH = 720

        /** Half an inch, the default in Word. */
        const val TAB_WIDTH = 720
    }
}
