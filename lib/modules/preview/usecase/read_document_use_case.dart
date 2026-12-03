import 'package:docx_pdf_converter/core/models/document_content.dart';
import 'package:docx_pdf_converter/core/services/repository/repository.dart';
import 'package:docx_pdf_converter/core/services/usecases/usecase.dart';
import 'package:injectable/injectable.dart';

/// Reads the content of the document at the given path.
@lazySingleton
class ReadDocumentUseCase extends UseCase<String, DocumentContent> {
  final Repository repository;

  ReadDocumentUseCase({required this.repository});

  @override
  Future<DocumentContent> call(String params) => repository.readDocument(params);
}
