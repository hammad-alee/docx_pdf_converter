import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:material_ui/material_ui.dart';

class MySnackBar {
  final BuildContext context;

  MySnackBar(this.context);

  void showError(String message) => _show(message, bgColor: R.palette.red);

  void showMessage(String message) => _show(message, duration: const Duration(seconds: 2), bgColor: R.palette.success);

  void _show(String message, {Duration duration = const Duration(seconds: 4, ), Color? bgColor}) {
    final messenger = ScaffoldMessenger.of(context);
    // Replace the current snackbar instead of queueing behind it.
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: duration,
        backgroundColor: bgColor??R.palette.primary.withValues(alpha: .8),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 16, color: R.palette.white),
        ),
      ),
    );
  }
}
