import 'package:injectable/injectable.dart';
import 'package:share_plus/share_plus.dart';

abstract class FileSharer {
  /// Opens the system share sheet for the PDF at [path].
  Future<void> sharePdf(String path);
}

@LazySingleton(as: FileSharer)
class FileSharerImpl implements FileSharer {
  @override
  Future<void> sharePdf(String path) => SharePlus.instance.share(ShareParams(files: [XFile(path, mimeType: 'application/pdf')]));
}
