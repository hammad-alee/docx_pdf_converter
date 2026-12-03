/// Thrown when a document could not be selected. [message] is safe to show to the user.
class DocumentPickException implements Exception {
  const DocumentPickException(this.message);

  final String message;

  @override
  String toString() => 'DocumentPickException: $message';
}
