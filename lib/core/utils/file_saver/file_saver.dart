import 'dart:io';

import 'package:docx_pdf_converter/core/errors/pdf_save_exception.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

abstract class FileSaver {
  /// Lets the user choose a folder and saves a copy of the PDF at [path] there.
  /// Returns false if the user cancels.
  /// Throws a [PdfSaveException] if the PDF can't be saved.
  Future<bool> savePdf(String path);
}

@LazySingleton(as: FileSaver)
class FileSaverImpl implements FileSaver {
  @override
  Future<bool> savePdf(String path) async {
    try {
      final file = File(path);
      final savedTo = await FilePicker.saveFile(fileName: file.uri.pathSegments.last, bytes: await file.readAsBytes(), mimeType: 'application/pdf');
      return savedTo != null;
    } on PlatformException {
      throw const PdfSaveException('Could not save the PDF there. Please try another folder.');
    } on FileSystemException {
      throw const PdfSaveException('This PDF no longer exists. Please convert the document again.');
    }
  }
}
