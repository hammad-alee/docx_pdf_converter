/// Thrown when a PDF could not be saved to the device. [message] is safe to show to the user.
class PdfSaveException implements Exception {
  const PdfSaveException(this.message);

  final String message;

  @override
  String toString() => 'PdfSaveException: $message';
}
