package com.aichsoft.docx_pdf_converter.pdf

import android.graphics.Canvas
import android.graphics.Picture

/** An area that is filled from top to bottom. All sizes are in twips, as in Word. */
internal interface PageArea {
    /** How much room there is in an empty area. */
    val contentHeight: Int
    val usedHeight: Int

    fun startNewPage()

    fun addSpace(height: Int)

    /** Runs [action] with a canvas whose origin is the top left corner of the area. */
    fun draw(action: (Canvas) -> Unit)

    fun hasRoomFor(height: Int): Boolean = usedHeight + height <= contentHeight
}

/** An endless area. It is used for a table inside a table cell, whose height has to be known before drawing it. */
internal class PictureArea(width: Int) : PageArea {
    private val picture = Picture()
    private val canvas = picture.beginRecording(width, MAX_HEIGHT)

    override val contentHeight = MAX_HEIGHT
    override var usedHeight = 0
        private set

    override fun startNewPage() = Unit

    override fun addSpace(height: Int) {
        usedHeight += height
    }

    override fun draw(action: (Canvas) -> Unit) = action(canvas)

    fun finish(): Picture = picture.apply { endRecording() }

    private companion object {
        const val MAX_HEIGHT = 10_000_000
    }
}
