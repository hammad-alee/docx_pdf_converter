part of 'repository.dart';

@LazySingleton(as: Repository)
class RepositoryImpl implements Repository {
  final LocalDataSource localDataSource;

  RepositoryImpl({required this.localDataSource});

  @override
  Future<PickedDocument?> pickDocument() => localDataSource.pickDocument();

  @override
  Future<DocumentContent> readDocument(String path) => localDataSource.readDocument(path);
}
