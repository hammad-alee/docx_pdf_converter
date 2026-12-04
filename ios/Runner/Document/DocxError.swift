/// Why a document could not be read. The raw value is the error code Flutter receives.
enum DocxError: String, Error {
  case fileNotFound = "file_not_found"
  case invalidDocument = "invalid_document"
  case protectedOrLegacy = "protected_or_legacy"
}
