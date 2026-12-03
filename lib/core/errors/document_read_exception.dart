/// Thrown when a document's content could not be read. [message] is safe to show to the user.
class DocumentReadException implements Exception {
  const DocumentReadException(this.message);

  final String message;

  @override
  String toString() => 'DocumentReadException: $message';
}
