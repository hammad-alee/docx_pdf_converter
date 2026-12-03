package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.RectF
import android.text.style.ReplacementSpan
import com.aichsoft.docx_pdf_converter.document.DocxImage

/** Draws a picture in a line of text, [width] by [height] twips large. */
internal class ImageSpan(
    private val image: DocxImage,
    private val width: Int,
    val height: Int,
    private val loader: ImageLoader,
) : ReplacementSpan() {

    override fun getSize(paint: Paint, text: CharSequence, start: Int, end: Int, metrics: Paint.FontMetricsInt?): Int =
        width

    override fun draw(
        canvas: Canvas,
        text: CharSequence,
        start: Int,
        end: Int,
        x: Float,
        top: Int,
        baseline: Int,
        bottom: Int,
        paint: Paint,
    ) {
        val target = RectF(x, (baseline - height).toFloat(), x + width, baseline.toFloat())
        val bitmap = loader.load(image, width)
        if (bitmap == null) {
            // Shows that something is missing, for example a drawing in a Windows-only format.
            canvas.drawRect(target, placeholderPaint)
            return
        }
        val visible = Rect(
            (bitmap.width * image.crop.left).toInt(),
            (bitmap.height * image.crop.top).toInt(),
            (bitmap.width * (1 - image.crop.right)).toInt(),
            (bitmap.height * (1 - image.crop.bottom)).toInt(),
        )
        canvas.drawBitmap(bitmap, visible, target, bitmapPaint)
    }

    private companion object {
        val bitmapPaint = Paint(Paint.FILTER_BITMAP_FLAG)
        val placeholderPaint = Paint().apply { color = Color.LTGRAY }
    }
}
