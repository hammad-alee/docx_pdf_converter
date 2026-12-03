/// Thrown when a page of a PDF could not be shown. [message] is safe to show to the user.
class PdfPageException implements Exception {
  const PdfPageException(this.message);

  final String message;

  @override
  String toString() => 'PdfPageException: $message';
}
