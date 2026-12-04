import Flutter

/// Answers Flutter's requests to read a document.
enum DocumentChannelHandler {
  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.aichsoft.docx_pdf_converter/document",
      binaryMessenger: messenger,
      codec: FlutterStandardMethodCodec.sharedInstance(),
      // A background task queue keeps parsing off the main thread, so the UI stays responsive.
      taskQueue: messenger.makeBackgroundTaskQueue?()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "readDocument": readDocument(call, result)
      default: result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func readDocument(_ call: FlutterMethodCall, _ result: FlutterResult) {
    let arguments = call.arguments as! [String: String]
    do {
      result(toMap(try DocxParser().parse(URL(fileURLWithPath: arguments["path"]!))))
    } catch {
      result(FlutterError(code: (error as! DocxError).rawValue, message: nil, details: nil))
    }
  }

  private static func toMap(_ document: DocxDocument) -> [String: Any?] {
    [
      "pageCount": document.pageCount,
      "paragraphs": document.paragraphs.map { paragraph in
        [
          "runs": textRuns(of: paragraph).map { ["text": $0.text, "bold": $0.format.bold, "italic": $0.format.italic] },
          "headingLevel": paragraph.headingLevel,
          "page": paragraph.page,
        ] as [String: Any?]
      },
    ]
  }

  /// The text preview shows the label of a list item as normal text, and no pictures.
  private static func textRuns(of paragraph: DocxParagraph) -> [DocxRun] {
    let label = paragraph.label.map { [DocxRun(text: "\($0.text) ", format: $0.format)] } ?? []
    return label + paragraph.runs.filter { $0.image == nil }
  }
}
