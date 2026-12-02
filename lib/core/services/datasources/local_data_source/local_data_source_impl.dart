part of 'local_data_source.dart';

@LazySingleton(as: LocalDataSource)
class LocalDataSourceImpl implements LocalDataSource {
  LocalImagePicker localImagePicker;

  LocalDataSourceImpl({
    required this.localImagePicker,
  });


}
