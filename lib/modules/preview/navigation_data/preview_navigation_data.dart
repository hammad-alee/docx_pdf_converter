import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/core/utils/go_router/routes_navigation.dart';

class PreviewNavigationData extends NavigationData {
  final PickedDocument pickedDocument;

  new({required this.pickedDocument});

  @override
  Map<String, dynamic> toJson() {
    return {};
  }
}
