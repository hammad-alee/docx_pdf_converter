import 'package:docx_pdf_converter/core/di/di.dart';
import 'package:docx_pdf_converter/core/models/picked_document.dart';
import 'package:docx_pdf_converter/core/utils/go_router/routes_constant.dart';
import 'package:docx_pdf_converter/core/utils/go_router/routes_navigation.dart';
import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:docx_pdf_converter/core/widgets/base_widget.dart';
import 'package:docx_pdf_converter/core/widgets/custom_snackbar.dart';
import 'package:docx_pdf_converter/core/widgets/material_button.dart';
import 'package:docx_pdf_converter/modules/home/provider/document_provider.dart';
import 'package:docx_pdf_converter/modules/home/usecase/pick_document_use_case.dart';
import 'package:docx_pdf_converter/modules/preview/navigation_data/preview_navigation_data.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

part 'home_screen.dart';

class Home extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DocumentProvider(pickDocumentUseCase: sl<PickDocumentUseCase>()),
      child: const HomeScreen(),
    );
  }
}
