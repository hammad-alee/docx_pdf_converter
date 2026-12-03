import 'package:docx_pdf_converter/core/models/pdf_file.dart';
import 'package:docx_pdf_converter/core/models/pdf_page_request.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/render_pdf_page_use_case.dart';
import 'package:flutter/foundation.dart';

class PdfViewerProvider extends ChangeNotifier {
  PdfViewerProvider({required this.pdf, required this.renderPdfPageUseCase});

  static const _zoomLevels = [1.0, 1.5, 2.0, 3.0];

  final PdfFile pdf;
  final RenderPdfPageUseCase renderPdfPageUseCase;

  int _zoomIndex = 0;

  double get zoom => _zoomLevels[_zoomIndex];

  bool get canZoomIn => _zoomIndex < _zoomLevels.length - 1;

  bool get canZoomOut => _zoomIndex > 0;

  void zoomIn() => _setZoomIndex(_zoomIndex + 1);

  void zoomOut() => _setZoomIndex(_zoomIndex - 1);

  Future<Uint8List> renderPage({required int index, required int width}) => renderPdfPageUseCase.call(PdfPageRequest(pdf: pdf, index: index, width: width));

  void _setZoomIndex(int index) {
    _zoomIndex = index;
    notifyListeners();
  }
}
