package com.aichsoft.docx_pdf_converter.document

import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File

class DocumentChannelHandler private constructor(private val parser: DocxParser) :
    MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "readDocument" -> readDocument(call, result)
            else -> result.notImplemented()
        }
    }

    private fun readDocument(call: MethodCall, result: MethodChannel.Result) {
        try {
            result.success(parser.parse(File(call.argument<String>("path")!!)).toMap())
        } catch (e: DocxException) {
            result.error(e.error.code, e.cause?.message, null)
        }
    }

    private fun DocxDocument.toMap() = mapOf(
        "pageCount" to pageCount,
        "paragraphs" to paragraphs.map { paragraph ->
            mapOf(
                "runs" to paragraph.runs.map {
                    mapOf(
                        "text" to it.text,
                        "bold" to it.bold,
                        "italic" to it.italic
                    )
                },
                "headingLevel" to paragraph.headingLevel,
                "page" to paragraph.page,
            )
        },
    )

    companion object {
        private const val CHANNEL_NAME = "com.aichsoft.docx_pdf_converter/document"

        fun register(messenger: BinaryMessenger) {
            // A background task queue keeps parsing off the main thread, so the UI stays responsive.
            MethodChannel(
                messenger,
                CHANNEL_NAME,
                StandardMethodCodec.INSTANCE,
                messenger.makeBackgroundTaskQueue()
            )
                .setMethodCallHandler(DocumentChannelHandler(DocxParser()))
        }
    }
}
