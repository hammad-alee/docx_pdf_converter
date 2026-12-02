import 'package:docx_pdf_converter/core/utils/go_router/not_found_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// this class is used for handling routes name
class Routes {
  static const splash = '/';
  static const home = '/home';

  static Widget errorWidget(BuildContext context, GoRouterState state) => const NotFoundScreen();
}
