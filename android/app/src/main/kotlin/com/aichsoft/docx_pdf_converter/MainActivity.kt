package com.aichsoft.docx_pdf_converter

import com.aichsoft.docx_pdf_converter.document.DocumentChannelHandler
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        DocumentChannelHandler.register(flutterEngine.dartExecutor.binaryMessenger)
    }
}
