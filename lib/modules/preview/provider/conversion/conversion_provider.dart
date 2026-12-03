import 'dart:async';

import 'package:docx_pdf_converter/core/errors/conversion_exception.dart';
import 'package:docx_pdf_converter/core/models/conversion_update.dart';
import 'package:docx_pdf_converter/core/models/pdf_file.dart';
import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/convert_document_use_case.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/share_pdf_use_case.dart';
import 'package:flutter/foundation.dart';

part 'conversion_state.dart';

/// Converts the document on the preview screen to PDF.
class ConversionProvider extends ChangeNotifier {
  ConversionProvider({required this.convertDocumentUseCase, required this.sharePdfUseCase});

  final ConvertDocumentUseCase convertDocumentUseCase;
  final SharePdfUseCase sharePdfUseCase;

  ConversionState _state = const ConversionIdle();
  StreamSubscription<ConversionUpdate>? _subscription;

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

  void cancel() {
    _subscription?.cancel();
    _setState(const ConversionIdle());
  }

  Future<void> share(PdfFile pdf) => sharePdfUseCase.call(pdf);

  void _onError(Object error, StackTrace stackTrace) {
    if (error is ConversionException) {
      _setState(ConversionFailed(error.message));
    } else {
      _setState(const ConversionFailed('Something went wrong. Please try again.'));
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  void _setState(ConversionState state) {
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    /// Leaving the screen stops the conversion. No more updates arrive after this.
    _subscription?.cancel();
    super.dispose();
  }
}
