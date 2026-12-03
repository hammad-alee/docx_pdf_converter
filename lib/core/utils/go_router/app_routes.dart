import 'package:docx_pdf_converter/core/utils/go_router/fade_transition_page.dart';
import 'package:docx_pdf_converter/core/utils/go_router/routes_constant.dart';
import 'package:docx_pdf_converter/core/utils/go_router/routes_navigation.dart';
import 'package:docx_pdf_converter/modules/home/screen/index.dart';
import 'package:docx_pdf_converter/modules/preview/navigation_data/preview_navigation_data.dart';
import 'package:docx_pdf_converter/modules/preview/screen/index.dart';
import 'package:docx_pdf_converter/modules/splash/view/index.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AppRouter {
  static final rootNavigatorKey = GlobalKey<NavigatorState>();

  static final GoRouter _router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: Routes.splash,
    routes: [
      GoRoute(
        name: Routes.splash,
        path: Routes.splash,
        pageBuilder: (context, state) => FadeTransitionPage(state: state, child: const Splash()),
      ),
      GoRoute(
        name: Routes.home,
        path: Routes.home,
        pageBuilder: (context, state) => FadeTransitionPage(state: state, child: const Home()),
      ),
      GoRoute(
        name: Routes.preview,
        path: Routes.preview,
        builder: (context, state) => Preview(navigationData: state.extra as PreviewNavigationData),
      ),
    ],
    observers: [NavigationObserver()],
    errorBuilder: (context, state) => Routes.errorWidget(context, state),
  );

  static GoRouter get router => _router;
}
