import 'package:docx_pdf_converter/core/errors/document_pick_exception.dart';
import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/core/services/usecases/usecase.dart';
import 'package:docx_pdf_converter/modules/home/usecase/pick_document_use_case.dart';
import 'package:flutter/foundation.dart';

part 'document_state.dart';

/// Holds the Word document the user selected on the home screen.
class DocumentProvider extends ChangeNotifier {
  DocumentProvider({required this.pickDocumentUseCase});

  final PickDocumentUseCase pickDocumentUseCase;

  DocumentState _state = const DocumentInitial();
  bool _disposed = false;

  DocumentState get state => _state;

  /// Returns the newly selected document, or null if nothing new was selected.
  Future<PickedDocument?> pickDocument() async {
    final previousState = _state;
    if (previousState is DocumentPicking) return null;

    _setState(const DocumentPicking());
    try {
      final document = await pickDocumentUseCase.call(NoParams());

      /// Cancelling the picker keeps whatever was on screen before.
      _setState(document == null ? previousState : DocumentPicked(document));
      return document;
    } on DocumentPickException catch (e) {
      _setState(DocumentPickFailed(e.message));
      return null;
    } catch (_) {
      /// An unexpected error is a bug: report it, but don't leave the button loading.
      _setState(previousState);
      rethrow;
    }
  }

  void _setState(DocumentState state) {
    /// The picker can return if the screen is closed or changed.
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
