import 'package:docx_pdf_converter/core/models/pdf_file.dart';
import 'package:docx_pdf_converter/core/services/repository/repository.dart';
import 'package:docx_pdf_converter/core/services/usecases/usecase.dart';
import 'package:injectable/injectable.dart';

/// Lets the user send a PDF to another app.
@lazySingleton
class SharePdfUseCase extends UseCase<PdfFile, void> {
  final Repository repository;

  SharePdfUseCase({required this.repository});

  @override
  Future<void> call(PdfFile params) => repository.sharePdf(params);
}
