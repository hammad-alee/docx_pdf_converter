part of 'conversion_provider.dart';

sealed class ConversionState {
  const ConversionState();
}

class ConversionIdle extends ConversionState {
  const ConversionIdle();
}

class ConversionRunning extends ConversionState {
  const ConversionRunning(this.percent);

  final int percent;
}

class ConversionDone extends ConversionState {
  const ConversionDone({required this.pdf, required this.duration, this.isSaved = false, this.saveError});

  final PdfFile pdf;
  final Duration duration;

  /// Whether the user saved a copy to their device.
  final bool isSaved;

  /// Why the last attempt to save failed, or null if it didn't.
  final String? saveError;
}

class ConversionFailed extends ConversionState {
  const ConversionFailed(this.message);

  final String message;
}
