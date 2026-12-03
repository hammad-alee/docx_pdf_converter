import 'package:equatable/equatable.dart';

/// A PDF this app created, stored at a local [path].
class PdfFile extends Equatable {
  const PdfFile({required this.path, required this.pageCount, required this.pageAspectRatio});

  final String path;
  final int pageCount;

  /// The width of the pages divided by their height.
  final double pageAspectRatio;

  @override
  List<Object?> get props => [path, pageCount, pageAspectRatio];
}
