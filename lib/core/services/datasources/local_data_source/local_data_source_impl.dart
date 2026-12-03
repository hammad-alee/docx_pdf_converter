part of 'local_data_source.dart';

@LazySingleton(as: LocalDataSource)
class LocalDataSourceImpl implements LocalDataSource {
  final LocalFilePicker localFilePicker;
  final DocumentChannel documentChannel;
  final FileSharer fileSharer;

  LocalDataSourceImpl({required this.localFilePicker, required this.documentChannel, required this.fileSharer});

  @override
  Future<PickedDocument?> pickDocument() => localFilePicker.pickDocxFile();

  @override
  Future<DocumentContent> readDocument(String path) => documentChannel.readDocument(path);

  @override
  Stream<ConversionUpdate> convertToPdf(PickedDocument document) async* {
    final folder = await getTemporaryDirectory();
    final pdfName = document.name.replaceFirst(RegExp(r'\.docx$', caseSensitive: false), '.pdf');
    yield* documentChannel.convertToPdf(sourcePath: document.path, pdfPath: '${folder.path}/$pdfName');
  }

  @override
  Future<void> sharePdf(PdfFile pdf) => fileSharer.sharePdf(pdf.path);
}
