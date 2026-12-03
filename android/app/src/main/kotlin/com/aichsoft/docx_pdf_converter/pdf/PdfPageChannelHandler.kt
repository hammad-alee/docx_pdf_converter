package com.aichsoft.docx_pdf_converter.pdf

import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File
import java.io.IOException

/** Gives Flutter the pages of a PDF as images, one at a time. */
class PdfPageChannelHandler private constructor(private val renderer: PdfPageRenderer) :
    MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "renderPage" -> renderPage(call, result)
            else -> result.notImplemented()
        }
    }

    private fun renderPage(call: MethodCall, result: MethodChannel.Result) {
        val pdf = File(call.argument<String>("path")!!)
        try {
            result.success(
                renderer.render(
                    pdf,
                    call.argument<Int>("index")!!,
                    call.argument<Int>("width")!!
                )
            )
        } catch (e: IOException) {
            result.error("render_failed", e.message, null)
        }
    }

    companion object {
        private const val CHANNEL_NAME = "com.aichsoft.docx_pdf_converter/pdf_pages"

        fun register(messenger: BinaryMessenger) {
            // A background task queue keeps drawing off the main thread, so scrolling stays smooth.
            MethodChannel(
                messenger,
                CHANNEL_NAME,
                StandardMethodCodec.INSTANCE,
                messenger.makeBackgroundTaskQueue(),
            ).setMethodCallHandler(PdfPageChannelHandler(PdfPageRenderer()))
        }
    }
}
