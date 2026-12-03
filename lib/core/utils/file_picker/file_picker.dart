import 'package:docx_pdf_converter/core/errors/document_pick_exception.dart';
import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

abstract class LocalFilePicker {
  /// Opens the system file picker filtered to .docx files.
  /// Returns null if the user cancels.
  /// Throws a [DocumentPickException] if the file can't be opened or isn't a .docx.
  Future<PickedDocument?> pickDocxFile();
}

@LazySingleton(as: LocalFilePicker)
class LocalFilePickerImpl implements LocalFilePicker {
  static const _docxExtension = 'docx';

  @override
  Future<PickedDocument?> pickDocxFile() async {
    final PlatformFile? file;
    try {
      file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: const [_docxExtension]);
    } on PlatformException {
      throw const DocumentPickException('Could not open the selected file. Please try again.');
    }

    if (file == null) return null;

    // Some Android file providers ignore the picker's filter, so check the extension again.
    if (file.extension?.toLowerCase() != _docxExtension) {
      throw const DocumentPickException('Only .docx files are supported.');
    }

    final path = file.path;
    if (path == null) {
      throw const DocumentPickException('This file is not available on your device.');
    }

    return PickedDocument(name: file.name, path: path);
  }
}
