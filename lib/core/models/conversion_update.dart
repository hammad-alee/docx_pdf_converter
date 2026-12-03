import 'package:docx_pdf_converter/core/models/pdf_file.dart';

/// What a running conversion reports: its progress, and the PDF at the end.
sealed class ConversionUpdate {
  const ConversionUpdate();
}

class ConversionProgress extends ConversionUpdate {
  const ConversionProgress(this.percent);

  /// How much of the document is drawn. At 100 the PDF still has to be saved.
  final int percent;
}

class ConversionCompleted extends ConversionUpdate {
  const ConversionCompleted(this.pdf);

  final PdfFile pdf;
}
