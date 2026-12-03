import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/core/utils/file_picker/file_picker.dart';
import 'package:injectable/injectable.dart';

part 'local_data_source_impl.dart';

abstract class LocalDataSource {
  /// Lets the user pick a .docx file. Returns null if the user cancels.
  Future<PickedDocument?> pickDocument();
}
