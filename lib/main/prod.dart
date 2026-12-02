// coverage: false
// coverage:ignore-file

import 'package:docx_pdf_converter/main/main_core.dart';

/// ENTRY POINT OF PROD APP
void main() async {
  initMainCore(environmentPath: 'env/.env_prod');
}
