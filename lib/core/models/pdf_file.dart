import 'package:equatable/equatable.dart';

/// A PDF this app created, stored at a local [path].
class PdfFile extends Equatable {
  const PdfFile({required this.path, required this.pageCount});

  final String path;
  final int pageCount;

  @override
  List<Object?> get props => [path, pageCount];
}
