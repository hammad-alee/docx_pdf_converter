import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:docx_pdf_converter/core/widgets/base_widget.dart';
import 'package:docx_pdf_converter/core/widgets/material_button.dart';
import 'package:docx_pdf_converter/modules/preview/navigation_data/preview_navigation_data.dart';
import 'package:material_ui/material_ui.dart';

part 'preview_screen.dart';

class Preview extends StatelessWidget {
  const new({super.key,required this.navigationData});

  final PreviewNavigationData navigationData;

  @override
  Widget build(BuildContext context) {
    return PreviewScreen(navigationData:navigationData);
  }
}
