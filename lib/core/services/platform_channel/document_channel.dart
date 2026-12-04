import 'dart:isolate';

import 'package:docx_pdf_converter/core/errors/conversion_exception.dart';
import 'package:docx_pdf_converter/core/errors/document_read_exception.dart';
import 'package:docx_pdf_converter/core/errors/pdf_page_exception.dart';
import 'package:docx_pdf_converter/core/models/conversion_update.dart';
import 'package:docx_pdf_converter/core/models/document_content.dart';
import 'package:docx_pdf_converter/core/models/pdf_file.dart';
import 'package:docx_pdf_converter/core/models/pdf_page_request.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

part 'document_channel_impl.dart';

abstract class DocumentChannel {
  /// Reads the content of the .docx file at [path].
  /// Throws a [DocumentReadException] if the file can't be read.
  Future<DocumentContent> readDocument(String path);

  /// Converts the .docx file at [sourcePath] and saves the PDF at [pdfPath].
  /// Cancelling the subscription stops the conversion.
  /// Emits a [ConversionException] if the document can't be converted.
  Stream<ConversionUpdate> convertToPdf({required String sourcePath, required String pdfPath});

  /// Returns a page of a PDF as a JPEG image.
  /// Throws a [PdfPageException] if the page can't be read.
  Future<Uint8List> renderPdfPage(PdfPageRequest request);
}
