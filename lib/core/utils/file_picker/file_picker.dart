import 'package:injectable/injectable.dart';

abstract class LocalImagePicker {
  /// This method returns the image path picked from gallery
  /// Output : if operation successful returns [String] tells image is picked successfully
  Future<String> getDocxFile();
}

@LazySingleton(as: LocalImagePicker)
class LocalImagePickerImpl implements LocalImagePicker {
  // final ImagePicker imagePicker;

  LocalImagePickerImpl();

  @override
  Future<String> getDocxFile() async {
    return "hello";
  }
}
