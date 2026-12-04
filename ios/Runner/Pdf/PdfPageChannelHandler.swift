import Flutter

/// Gives Flutter the pages of a PDF as images, one at a time.
enum PdfPageChannelHandler {
  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.aichsoft.docx_pdf_converter/pdf_pages",
      binaryMessenger: messenger,
      codec: FlutterStandardMethodCodec.sharedInstance(),
      // A background task queue keeps drawing off the main thread, so scrolling stays smooth.
      taskQueue: messenger.makeBackgroundTaskQueue?()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "renderPage": renderPage(call, result)
      default: result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func renderPage(_ call: FlutterMethodCall, _ result: FlutterResult) {
    let arguments = call.arguments as! [String: Any]
    let pdf = URL(fileURLWithPath: arguments["path"] as! String)
    let image = PdfPageRenderer().render(pdf, index: arguments["index"] as! Int, width: arguments["width"] as! Int)
    if let image {
      result(FlutterStandardTypedData(bytes: image))
    } else {
      result(FlutterError(code: "render_failed", message: nil, details: nil))
    }
  }
}
