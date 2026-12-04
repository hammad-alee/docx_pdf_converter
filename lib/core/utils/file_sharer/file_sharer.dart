import 'package:injectable/injectable.dart';
import 'package:share_plus/share_plus.dart';

abstract class FileSharer {
  /// Opens the system share sheet for the PDF at [path].
  Future<void> sharePdf(String path);
}

@LazySingleton(as: FileSharer)
class FileSharerImpl implements FileSharer {
  @override
  Future<void> sharePdf(String path) {
    final file = XFile(path, mimeType: 'application/pdf');
    // Without a title, the share sheet of iOS doesn't show which file is shared.
    return SharePlus.instance.share(ShareParams(files: [file], title: file.name));
  }
}
