import 'package:docx_pdf_converter/core/di/di.dart';
import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:docx_pdf_converter/core/widgets/base_widget.dart';
import 'package:docx_pdf_converter/core/widgets/material_button.dart';
import 'package:docx_pdf_converter/modules/home/provider/document_provider.dart';
import 'package:docx_pdf_converter/modules/home/usecase/pick_file_use_case.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

part 'home_screen.dart';

class Home extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DocumentProvider(pickFileUseCase: sl<PickFileUseCase>()),
      child: const HomeScreen(),
    );
  }
}
