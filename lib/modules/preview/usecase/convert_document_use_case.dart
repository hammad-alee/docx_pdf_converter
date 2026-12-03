import 'package:docx_pdf_converter/core/models/conversion_update.dart';
import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/core/services/repository/repository.dart';
import 'package:docx_pdf_converter/core/services/usecases/usecase.dart';
import 'package:injectable/injectable.dart';

/// Converts a Word document to PDF, reporting progress along the way.
@lazySingleton
class ConvertDocumentUseCase extends StreamUseCase<PickedDocument, ConversionUpdate> {
  final Repository repository;

  ConvertDocumentUseCase({required this.repository});

  @override
  Stream<ConversionUpdate> call(PickedDocument params) => repository.convertToPdf(params);
}
