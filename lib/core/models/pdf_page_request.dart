import 'package:docx_pdf_converter/core/models/pdf_file.dart';
import 'package:equatable/equatable.dart';

/// Asks for one page of a PDF as an image.
class PdfPageRequest extends Equatable {
  const PdfPageRequest({required this.pdf, required this.index, required this.width});

  final PdfFile pdf;

  /// The first page is 0.
  final int index;

  /// The width of the image in pixels.
  final int width;

  @override
  List<Object?> get props => [pdf, index, width];
}
