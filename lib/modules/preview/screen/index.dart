import 'package:docx_pdf_converter/core/di/di.dart';
import 'package:docx_pdf_converter/core/models/document_content.dart';
import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:docx_pdf_converter/core/widgets/base_widget.dart';
import 'package:docx_pdf_converter/core/widgets/material_button.dart';
import 'package:docx_pdf_converter/modules/preview/navigation_data/preview_navigation_data.dart';
import 'package:docx_pdf_converter/modules/preview/provider/preview_provider.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/read_document_use_case.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

part 'document_text_view.dart';
part 'preview_screen.dart';

class Preview extends StatelessWidget {
  const new({super.key, required this.navigationData});

  final PreviewNavigationData navigationData;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PreviewProvider(readDocumentUseCase: sl<ReadDocumentUseCase>())..loadDocument(navigationData.pickedDocument.path),
      child: PreviewScreen(navigationData: navigationData),
    );
  }
}
