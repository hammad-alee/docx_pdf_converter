part of 'document_channel.dart';

@LazySingleton(as: DocumentChannel)
class DocumentChannelImpl implements DocumentChannel {
  static const _channel = MethodChannel('com.aichsoft.docx_pdf_converter/document');
  static const _conversionChannel = EventChannel('com.aichsoft.docx_pdf_converter/conversion');
  static const _pdfPagesChannel = MethodChannel('com.aichsoft.docx_pdf_converter/pdf_pages');

  @override
  Future<DocumentContent> readDocument(String path) async {
    try {
      final token = RootIsolateToken.instance!;
      return await Isolate.run(() => _readInBackground(path, token));
    } on PlatformException catch (e) {
      throw DocumentReadException(_messageFor(e.code) ?? 'Could not read this document. Please try again.');
    } on MissingPluginException {
      throw const DocumentReadException('Reading documents is not supported on this device yet.');
    }
  }

  @override
  Stream<ConversionUpdate> convertToPdf({required String sourcePath, required String pdfPath}) => _conversionChannel
      .receiveBroadcastStream({'sourcePath': sourcePath, 'pdfPath': pdfPath})
      .map((event) => _updateFrom(event as Map, pdfPath))
      .handleError((Object e) => throw ConversionException(_messageFor((e as PlatformException).code) ?? 'Could not convert this document. Please try again.'), test: (e) => e is PlatformException);

  @override
  Future<Uint8List> renderPdfPage(PdfPageRequest request) async {
    try {
      final image = await _pdfPagesChannel.invokeMethod<Uint8List>('renderPage', {'path': request.pdf.path, 'index': request.index, 'width': request.width});
      return image!;
    } on PlatformException {
      throw const PdfPageException('Could not show this page. Please convert the document again.');
    }
  }

  /// Static, because an isolate can't be given this object.
  static Future<DocumentContent> _readInBackground(String path, RootIsolateToken token) async {
    // Lets this isolate use platform channels.
    BackgroundIsolateBinaryMessenger.ensureInitialized(token);
    final content = await _channel.invokeMapMethod<String, Object?>('readDocument', {'path': path});
    return DocumentContent(pageCount: content!['pageCount'] as int?, paragraphs: [for (final paragraph in content['paragraphs']! as List) _paragraphFrom(paragraph as Map)]);
  }

  ConversionUpdate _updateFrom(Map<Object?, Object?> event, String pdfPath) => switch (event['pageCount']) {
    final int pageCount => ConversionCompleted(PdfFile(path: pdfPath, pageCount: pageCount, pageAspectRatio: event['pageAspectRatio']! as double)),
    _ => ConversionProgress(event['progress']! as int),
  };

  static DocumentParagraph _paragraphFrom(Map<Object?, Object?> map) => DocumentParagraph(
    page: map['page']! as int,
    headingLevel: map['headingLevel'] as int?,
    runs: [for (final run in (map['runs']! as List).cast<Map<Object?, Object?>>()) DocumentRun(text: run['text']! as String, bold: run['bold']! as bool, italic: run['italic']! as bool)],
  );

  /// The codes are defined in DocxError and ConversionStreamHandler on the native side.
  String? _messageFor(String code) => switch (code) {
    'file_not_found' => 'This file no longer exists. Please select it again.',
    'invalid_document' => 'This file is damaged or is not a Word document.',
    'protected_or_legacy' => 'This file is password-protected or uses the old .doc format. Save it as a .docx without a password and try again.',
    'write_failed' => 'Could not save the PDF. Check that your device has enough free space.',
    'out_of_memory' => 'This document is too large for your device to convert.',
    _ => null,
  };
}
