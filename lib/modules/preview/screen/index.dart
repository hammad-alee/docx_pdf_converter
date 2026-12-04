import 'dart:math' as math;
import 'dart:typed_data';

import 'package:docx_pdf_converter/core/di/di.dart';
import 'package:docx_pdf_converter/core/errors/pdf_page_exception.dart';
import 'package:docx_pdf_converter/core/models/document_content.dart';
import 'package:docx_pdf_converter/core/models/pdf_file.dart';
import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/core/utils/go_router/routes_navigation.dart';
import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:docx_pdf_converter/core/widgets/base_widget.dart';
import 'package:docx_pdf_converter/core/widgets/custom_snackbar.dart';
import 'package:docx_pdf_converter/core/widgets/material_button.dart';
import 'package:docx_pdf_converter/modules/preview/navigation_data/preview_navigation_data.dart';
import 'package:docx_pdf_converter/modules/preview/provider/conversion/conversion_provider.dart';
import 'package:docx_pdf_converter/modules/preview/provider/pdf_viewer/pdf_viewer_provider.dart';
import 'package:docx_pdf_converter/modules/preview/provider/preview/preview_provider.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/convert_document_use_case.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/read_document_use_case.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/render_pdf_page_use_case.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/save_pdf_use_case.dart';
import 'package:docx_pdf_converter/modules/preview/usecase/share_pdf_use_case.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

part 'widgets/conversion_bar.dart';
part 'widgets/conversion_dialog.dart';
part 'widgets/document_text_view.dart';
part 'widgets/pdf_viewer_sheet.dart';
part 'preview_screen.dart';

class Preview extends StatelessWidget {
  const new({super.key, required this.navigationData});

  final PreviewNavigationData navigationData;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PreviewProvider(readDocumentUseCase: sl<ReadDocumentUseCase>())..loadDocument(navigationData.pickedDocument.path)),
        ChangeNotifierProvider(
          create: (_) => ConversionProvider(convertDocumentUseCase: sl<ConvertDocumentUseCase>(), sharePdfUseCase: sl<SharePdfUseCase>(), savePdfUseCase: sl<SavePdfUseCase>()),
        ),
      ],
      child: PreviewScreen(navigationData: navigationData),
    );
  }
}
