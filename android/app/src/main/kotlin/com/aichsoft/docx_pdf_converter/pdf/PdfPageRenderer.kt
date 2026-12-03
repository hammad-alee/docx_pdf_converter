package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import java.io.ByteArrayOutputStream
import java.io.File

/** Turns pages of a PDF into images, so they can be shown on screen. */
class PdfPageRenderer {
    /** Returns page [index] (starting at 0) as a JPEG that is [width] pixels wide. */
    fun render(pdf: File, index: Int, width: Int): ByteArray =
        ParcelFileDescriptor.open(pdf, ParcelFileDescriptor.MODE_READ_ONLY).use { descriptor ->
            PdfRenderer(descriptor).use { renderer ->
                renderer.openPage(index).use { page -> toJpeg(page, width) }
            }
        }

    private fun toJpeg(page: PdfRenderer.Page, width: Int): ByteArray {
        val bitmap =
            Bitmap.createBitmap(width, width * page.height / page.width, Bitmap.Config.ARGB_8888)
        bitmap.eraseColor(Color.WHITE) // A PDF page has no background of its own.
        page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)

        // PNG takes several times as long, and at this quality the difference isn't visible.
        val jpeg = ByteArrayOutputStream()
        bitmap.compress(Bitmap.CompressFormat.JPEG, JPEG_QUALITY, jpeg)
        bitmap.recycle()
        return jpeg.toByteArray()
    }

    private companion object {
        const val JPEG_QUALITY = 95
    }
}
