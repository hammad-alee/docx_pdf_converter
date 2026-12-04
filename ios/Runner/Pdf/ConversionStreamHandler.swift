import Flutter

/// Converts a document while Flutter listens to the stream, and stops when it no longer does.
final class ConversionStreamHandler: NSObject, FlutterStreamHandler {
  /// Runs one conversion at a time, so a new one waits until a cancelled one has let go of the output file.
  private let queue: OperationQueue = {
    let queue = OperationQueue()
    queue.maxConcurrentOperationCount = 1
    queue.qualityOfService = .userInitiated
    return queue
  }()

  static func register(with messenger: FlutterBinaryMessenger) {
    FlutterEventChannel(name: "com.aichsoft.docx_pdf_converter/conversion", binaryMessenger: messenger)
      .setStreamHandler(ConversionStreamHandler())
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    let paths = arguments as! [String: String]
    queue.addOperation(
      ConversionOperation(
        source: URL(fileURLWithPath: paths["sourcePath"]!), output: URL(fileURLWithPath: paths["pdfPath"]!), events: events
      )
    )
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    queue.cancelAllOperations()
    return nil
  }
}

private final class ConversionOperation: Operation {
  private let source: URL
  private let output: URL
  private let events: FlutterEventSink

  init(source: URL, output: URL, events: @escaping FlutterEventSink) {
    self.source = source
    self.output = output
    self.events = events
  }

  override func main() {
    do {
      let document = try DocxParser().parse(source)
      var lastPercent = 0
      let pageCount = try PdfGenerator().generate(document, source: source, output: output) { percent in
        if isCancelled { throw CancellationError() }
        if percent > lastPercent { send(["progress": percent]) }
        lastPercent = percent
      }
      send([
        "pageCount": pageCount,
        "pageAspectRatio": Double(document.pageSetup.width / document.pageSetup.height),
      ])
      send(FlutterEndOfEventStream)
    } catch {
      try? FileManager.default.removeItem(at: output) // It may be half written.
      // Nobody is listening any more after cancelling.
      if !(error is CancellationError) { fail(error) }
    }
  }

  private func fail(_ error: Error) {
    NSLog("PDF conversion failed: \(error)")
    let code: String
    switch error {
    case let error as DocxError: code = error.rawValue
    case is PdfWriteError: code = "write_failed"
    default: code = "conversion_failed"
    }
    send(FlutterError(code: code, message: nil, details: nil))
    send(FlutterEndOfEventStream)
  }

  /// Flutter cancels on the main thread too, so nothing is sent after that.
  private func send(_ event: Any) {
    DispatchQueue.main.async { [self] in
      if !isCancelled { events(event) }
    }
  }
}
