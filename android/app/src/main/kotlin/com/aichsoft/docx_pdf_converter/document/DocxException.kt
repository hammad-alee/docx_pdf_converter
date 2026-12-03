package com.aichsoft.docx_pdf_converter.document

/** Why a document could not be read. [code] is the error code Flutter receives. */
enum class DocxError(val code: String) {
    FILE_NOT_FOUND("file_not_found"),
    INVALID_DOCUMENT("invalid_document"),
    PROTECTED_OR_LEGACY("protected_or_legacy"),
}

class DocxException(val error: DocxError, cause: Throwable? = null) : Exception(error.code, cause)
