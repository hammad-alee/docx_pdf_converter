import 'package:docx_pdf_converter/app/my_app.dart';
import 'package:docx_pdf_converter/core/di/di.dart';
import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final mediaData = MediaQueryData.fromView(WidgetsBinding.instance.platformDispatcher.views.single);
  R.setData(mediaData);
  configureDependencies();
  runApp(MyApp());
}
