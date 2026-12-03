import 'package:equatable/equatable.dart';

class DocumentContent extends Equatable {
  const DocumentContent({required this.paragraphs, required this.pageCount});

  final List<DocumentParagraph> paragraphs;

  /// Null if the file don't tells page breaks.
  final int? pageCount;

  bool get hasText => paragraphs.any((paragraph) => paragraph.runs.any((run) => run.text.trim().isNotEmpty));

  @override
  List<Object?> get props => [paragraphs, pageCount];
}

class DocumentParagraph extends Equatable {
  const DocumentParagraph({required this.runs, required this.page, this.headingLevel});

  final List<DocumentRun> runs;

  final int page;

  /// 1 to 9 for headings, null for normal text.
  final int? headingLevel;

  @override
  List<Object?> get props => [runs, page, headingLevel];
}

/// A piece of text with the same formatting throughout.
class DocumentRun extends Equatable {
  const DocumentRun({required this.text, this.bold = false, this.italic = false});

  final String text;
  final bool bold;
  final bool italic;

  @override
  List<Object?> get props => [text, bold, italic];
}
