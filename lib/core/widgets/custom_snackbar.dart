import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:material_ui/material_ui.dart';

class MySnackBar {
  final BuildContext context;

  MySnackBar(this.context);

  void showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: R.palette.primary.withValues(alpha: .8),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 16, color: R.palette.white),
        ),
      ),
    );
  }
}
