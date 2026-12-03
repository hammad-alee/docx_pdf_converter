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
  const ConversionDone({required this.pdf, required this.duration});

  final PdfFile pdf;
  final Duration duration;
}

class ConversionFailed extends ConversionState {
  const ConversionFailed(this.message);

  final String message;
}
