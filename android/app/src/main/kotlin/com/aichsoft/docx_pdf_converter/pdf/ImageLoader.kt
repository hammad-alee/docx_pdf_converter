package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import com.aichsoft.docx_pdf_converter.document.DocxImage
import java.io.Closeable
import java.io.File
import java.util.zip.ZipFile
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * Loads the pictures of a .docx file, no larger than the PDF needs them.
 *
 * PdfDocument keeps every picture in memory until the PDF is saved. So all pictures together get a
 * fixed amount of memory, and a document with very many of them gets less sharp ones.
 */
internal class ImageLoader(docx: File, images: List<DocxImage>) : Closeable {
    private val zip = ZipFile(docx)
    private val bitmaps = mutableMapOf<Pair<String, Int>, Bitmap?>()
    private val maxPixels = Runtime.getRuntime().maxMemory() / 2 / BYTES_PER_PIXEL / images.distinct().size.coerceAtLeast(1)

    /** Returns the whole picture, also if it is cropped, or null if Android can't read this kind of file. */
    fun load(image: DocxImage, shownWidth: Int): Bitmap? {
        val visiblePart = 1 - image.crop.left - image.crop.right
        val width = (shownWidth * PIXELS_PER_INCH / TWIPS_PER_INCH / visiblePart).roundToInt().coerceAtLeast(1)
        return bitmaps.getOrPut(image.part to width) { decode(image.part, width) }
    }

    override fun close() = zip.close()

    private fun decode(part: String, wantedWidth: Int): Bitmap? {
        val entry = zip.getEntry(part) ?: return null
        val size = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        zip.getInputStream(entry).use { BitmapFactory.decodeStream(it, null, size) }
        if (size.outWidth <= 0 || size.outHeight <= 0) return null

        val ratio = size.outHeight.toFloat() / size.outWidth
        val width = minOf(wantedWidth, size.outWidth, sqrt(maxPixels / ratio).toInt()).coerceAtLeast(1)
        // The decoder can only divide the size by 2, 4, 8 and so on. The rest is done afterwards.
        val options = BitmapFactory.Options().apply { inSampleSize = (size.outWidth / width).takeHighestOneBit() }
        val bitmap = zip.getInputStream(entry).use { BitmapFactory.decodeStream(it, null, options) } ?: return null
        if (bitmap.width <= width) return bitmap
        return Bitmap.createScaledBitmap(bitmap, width, (width * ratio).roundToInt().coerceAtLeast(1), true)
            .also { bitmap.recycle() }
    }

    private companion object {
        const val BYTES_PER_PIXEL = 4
        const val TWIPS_PER_INCH = 1440f

        /** Sharp enough for reading and normal printing. */
        const val PIXELS_PER_INCH = 150
    }
}
