part of 'document_channel.dart';

@LazySingleton(as: DocumentChannel)
class DocumentChannelImpl implements DocumentChannel {
  static const _channel = MethodChannel('com.aichsoft.docx_pdf_converter/document');

  @override
  Future<DocumentContent> readDocument(String path) async {
    try {
      final content = await _channel.invokeMapMethod<String, Object?>('readDocument', {'path': path});
      return DocumentContent(pageCount: content!['pageCount'] as int?, paragraphs: [for (final paragraph in content['paragraphs']! as List) _paragraphFrom(paragraph as Map)]);
    } on PlatformException catch (e) {
      throw DocumentReadException(_messageFor(e.code));
    } on MissingPluginException {
      throw const DocumentReadException('Reading documents is not supported on this device yet.');
    }
  }

  DocumentParagraph _paragraphFrom(Map<Object?, Object?> map) => DocumentParagraph(
    page: map['page']! as int,
    headingLevel: map['headingLevel'] as int?,
    runs: [for (final run in (map['runs']! as List).cast<Map<Object?, Object?>>()) DocumentRun(text: run['text']! as String, bold: run['bold']! as bool, italic: run['italic']! as bool)],
  );

  /// The codes are defined in DocxError on the native side.
  String _messageFor(String code) => switch (code) {
    'file_not_found' => 'This file no longer exists. Please select it again.',
    'invalid_document' => 'This file is damaged or is not a Word document.',
    'protected_or_legacy' => 'This file is password-protected or uses the old .doc format. Save it as a .docx without a password and try again.',
    _ => 'Could not read this document. Please try again.',
  };
}
