import 'dart:typed_data';

import 'package:docx_pdf_converter/core/models/pdf_page_request.dart';
import 'package:docx_pdf_converter/core/services/repository/repository.dart';
import 'package:docx_pdf_converter/core/services/usecases/usecase.dart';
import 'package:injectable/injectable.dart';

/// Turns a page of a PDF into an image.
@lazySingleton
class RenderPdfPageUseCase extends UseCase<PdfPageRequest, Uint8List> {
  final Repository repository;

  RenderPdfPageUseCase({required this.repository});

  @override
  Future<Uint8List> call(PdfPageRequest params) => repository.renderPdfPage(params);
}
