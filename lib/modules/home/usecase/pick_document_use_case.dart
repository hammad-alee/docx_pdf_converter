import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/core/services/repository/repository.dart';
import 'package:docx_pdf_converter/core/services/usecases/usecase.dart';
import 'package:injectable/injectable.dart';

@singleton
class PickDocumentUseCase extends UseCase<NoParams, PickedDocument?>{
  final Repository repository;

  PickDocumentUseCase({required this.repository});
  @override
  Future<PickedDocument?> call(params) {
    return repository.pickDocument();
  }

}