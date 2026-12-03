import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/core/services/datasources/local_data_source/local_data_source.dart';
import 'package:injectable/injectable.dart';

part 'repository_imp.dart';

abstract class Repository {
  /// Lets the user pick a .docx file. Returns null if the user cancels.
  Future<PickedDocument?> pickDocument();
}
