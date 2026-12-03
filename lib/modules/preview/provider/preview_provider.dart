import 'package:docx_pdf_converter/core/errors/document_read_exception.dart';
import 'package:docx_pdf_converter/core/models/document_content.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/read_document_use_case.dart';
import 'package:flutter/foundation.dart';

part 'preview_state.dart';

/// Loads the content of the selected document for the preview screen.
class PreviewProvider extends ChangeNotifier {
  PreviewProvider({required this.readDocumentUseCase});

  final ReadDocumentUseCase readDocumentUseCase;

  PreviewState _state = const PreviewLoading();
  bool _disposed = false;

  PreviewState get state => _state;

  Future<void> loadDocument(String path) async {
    try {
      _setState(PreviewReady(await readDocumentUseCase.call(path)));
    } on DocumentReadException catch (e) {
      _setState(PreviewFailed(e.message));
    } catch (_) {
      // An unexpected error is a bug: report it, but don't leave the screen loading.
      _setState(const PreviewFailed('Something went wrong. Please try again.'));
      rethrow;
    }
  }

  void _setState(PreviewState state) {
    // The user can go back while the document is still loading.
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
