import 'dart:async';

import 'package:docx_pdf_converter/core/errors/conversion_exception.dart';
import 'package:docx_pdf_converter/core/errors/pdf_save_exception.dart';
import 'package:docx_pdf_converter/core/models/conversion_update.dart';
import 'package:docx_pdf_converter/core/models/pdf_file.dart';
import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/convert_document_use_case.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/save_pdf_use_case.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/share_pdf_use_case.dart';
import 'package:flutter/foundation.dart';

part 'conversion_state.dart';

/// Converts the document on the preview screen to PDF.
class ConversionProvider extends ChangeNotifier {
  ConversionProvider({required this.convertDocumentUseCase, required this.sharePdfUseCase, required this.savePdfUseCase});

  final ConvertDocumentUseCase convertDocumentUseCase;
  final SharePdfUseCase sharePdfUseCase;
  final SavePdfUseCase savePdfUseCase;

  ConversionState _state = const ConversionIdle();
  StreamSubscription<ConversionUpdate>? _subscription;
  bool _disposed = false;

  ConversionState get state => _state;

  void convert(PickedDocument document) {
    if (_state is ConversionRunning) return;

    _setState(const ConversionRunning(0));
    final stopwatch = Stopwatch()..start();
    _subscription = convertDocumentUseCase
        .call(document)
        .listen(
          (update) => _setState(switch (update) {
            ConversionProgress(:final percent) => ConversionRunning(percent),
            ConversionCompleted(:final pdf) => ConversionDone(pdf: pdf, duration: stopwatch.elapsed),
          }),
          onError: _onError,
          cancelOnError: true,
        );
  }

  /// Stops a running conversion. A finished PDF is kept.
  void cancel() {
    if (_state is! ConversionRunning) return;
    _subscription?.cancel();
    _setState(const ConversionIdle());
  }

  Future<void> share(PdfFile pdf) => sharePdfUseCase.call(pdf);

  /// Returns whether the PDF was saved. It isn't if the user cancels or if saving fails.
  Future<bool> save(ConversionDone done) async {
    try {
      final isSaved = await savePdfUseCase.call(done.pdf);
      // Removes the message of an earlier attempt that failed.
      if (isSaved) _setState(ConversionDone(pdf: done.pdf, duration: done.duration));
      return isSaved;
    } on PdfSaveException catch (e) {
      _setState(ConversionDone(pdf: done.pdf, duration: done.duration, saveError: e.message));
      return false;
    }
  }

  void _onError(Object error, StackTrace stackTrace) {
    if (error is ConversionException) {
      _setState(ConversionFailed(error.message));
    } else {
      _setState(const ConversionFailed('Something went wrong. Please try again.'));
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  void _setState(ConversionState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    /// Leaving the screen stops the conversion.
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
