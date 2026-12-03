part of 'repository.dart';

@LazySingleton(as: Repository)
class RepositoryImpl implements Repository {
  final LocalDataSource localDataSource;

  RepositoryImpl({required this.localDataSource});

  @override
  Future<PickedDocument?> pickDocument() => localDataSource.pickDocument();

  @override
  Future<DocumentContent> readDocument(String path) => localDataSource.readDocument(path);

  @override
  Stream<ConversionUpdate> convertToPdf(PickedDocument document) => localDataSource.convertToPdf(document);

  @override
  Future<void> sharePdf(PdfFile pdf) => localDataSource.sharePdf(pdf);

  @override
  Future<bool> savePdf(PdfFile pdf) => localDataSource.savePdf(pdf);

  @override
  Future<Uint8List> renderPdfPage(PdfPageRequest request) => localDataSource.renderPdfPage(request);
}
