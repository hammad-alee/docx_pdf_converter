package com.aichsoft.docx_pdf_converter.pdf

import android.content.res.AssetManager
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.aichsoft.docx_pdf_converter.document.DocxException
import com.aichsoft.docx_pdf_converter.document.DocxParser
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors
import java.util.concurrent.Future

class ConversionStreamHandler private constructor(assets: AssetManager) : EventChannel.StreamHandler {
    private val pdfGenerator = PdfGenerator(assets)

    // One thread, so a new conversion waits until a cancelled one has let go of the output file.
    private val executor = Executors.newSingleThreadExecutor()
    private val mainThread = Handler(Looper.getMainLooper())
    private var conversion: Future<*>? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val paths = arguments as Map<*, *>
        val source = File(paths["sourcePath"] as String)
        val output = File(paths["pdfPath"] as String)
        conversion = executor.submit { convert(source, output, events) }
    }

    override fun onCancel(arguments: Any?) {
        conversion?.cancel(true) // Interrupts the thread if the conversion is still running.
        conversion = null
    }

    private fun convert(source: File, output: File, events: EventChannel.EventSink) {
        try {
            val document = DocxParser().parse(source)
            val pageCount = pdfGenerator.generate(document, source, output) { percent ->
                mainThread.post { events.success(mapOf("progress" to percent)) }
            }
            mainThread.post {
                events.success(
                    mapOf(
                        "pageCount" to pageCount,
                        "pageAspectRatio" to document.pageSetup.width.toDouble() / document.pageSetup.height,
                    ),
                )
                events.endOfStream()
            }
        } catch (_: InterruptedException) {
            output.delete() // Flutter cancelled, so nobody is listening any more.
        } catch (e: DocxException) {
            fail(e.error.code, e, output, events)
        } catch (e: IOException) {
            fail("write_failed", e, output, events)
        } catch (e: OutOfMemoryError) {
            fail("out_of_memory", e, output, events)
        } catch (e: RuntimeException) {
            fail("conversion_failed", e, output, events)
        }
    }

    private fun fail(code: String, cause: Throwable, output: File, events: EventChannel.EventSink) {
        Log.e("PdfConversion", code, cause)
        output.delete() // It may be half written.
        mainThread.post {
            events.error(code, cause.message, null)
            events.endOfStream()
        }
    }

    companion object {
        private const val CHANNEL_NAME = "com.aichsoft.docx_pdf_converter/conversion"

        fun register(messenger: BinaryMessenger, assets: AssetManager) {
            EventChannel(messenger, CHANNEL_NAME).setStreamHandler(ConversionStreamHandler(assets))
        }
    }
}
