import 'package:docx_pdf_converter/core/errors/document_read_exception.dart';
import 'package:docx_pdf_converter/core/models/document_content.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

part 'document_channel_impl.dart';

abstract class DocumentChannel {
  /// Reads the content of the .docx file at [path].
  /// Throws a [DocumentReadException] if the file can't be read.
  Future<DocumentContent> readDocument(String path);
}
