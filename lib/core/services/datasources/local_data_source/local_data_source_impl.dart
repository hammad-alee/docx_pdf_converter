part of 'local_data_source.dart';

@LazySingleton(as: LocalDataSource)
class LocalDataSourceImpl implements LocalDataSource {
  final LocalFilePicker localFilePicker;
  final DocumentChannel documentChannel;

  LocalDataSourceImpl({required this.localFilePicker, required this.documentChannel});

  @override
  Future<PickedDocument?> pickDocument() => localFilePicker.pickDocxFile();

  @override
  Future<DocumentContent> readDocument(String path) => documentChannel.readDocument(path);
}
