import 'package:docx_pdf_converter/core/models/conversion_update.dart';
import 'package:docx_pdf_converter/core/models/document_content.dart';
import 'package:docx_pdf_converter/core/models/pdf_file.dart';
import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/core/services/platform_channel/document_channel.dart';
import 'package:docx_pdf_converter/core/utils/file_picker/file_picker.dart';
import 'package:docx_pdf_converter/core/utils/file_sharer/file_sharer.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';

part 'local_data_source_impl.dart';

abstract class LocalDataSource {
  /// Lets the user pick a .docx file. Returns null if the user cancels.
  Future<PickedDocument?> pickDocument();

  /// Reads the content of the .docx file at [path].
  /// Throws a DocumentReadException if the file can't be read.
  Future<DocumentContent> readDocument(String path);

  /// Converts [document] to a PDF in the app's temporary folder.
  /// Cancelling the subscription stops the conversion.
  /// Emits a ConversionException if the document can't be converted.
  Stream<ConversionUpdate> convertToPdf(PickedDocument document);

  /// Opens the system share sheet for [pdf].
  Future<void> sharePdf(PdfFile pdf);
}
