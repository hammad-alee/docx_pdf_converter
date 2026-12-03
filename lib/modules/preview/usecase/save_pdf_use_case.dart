import 'package:docx_pdf_converter/core/models/pdf_file.dart';
import 'package:docx_pdf_converter/core/services/repository/repository.dart';
import 'package:docx_pdf_converter/core/services/usecases/usecase.dart';
import 'package:injectable/injectable.dart';

/// Saves a PDF to a folder the user chooses. Returns false if the user cancels.
@lazySingleton
class SavePdfUseCase extends UseCase<PdfFile, bool> {
  final Repository repository;

  SavePdfUseCase({required this.repository});

  @override
  Future<bool> call(PdfFile params) => repository.savePdf(params);
}
