/// Thrown when a document could not be converted to PDF. [message] is safe to show to the user.
class ConversionException implements Exception {
  const ConversionException(this.message);

  final String message;

  @override
  String toString() => 'ConversionException: $message';
}
