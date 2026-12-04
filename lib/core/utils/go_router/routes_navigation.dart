import 'package:docx_pdf_converter/core/utils/go_router/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:injectable/injectable.dart';

abstract class Navigation {
  /// this method is used to move from one route to another without saving prev state of route stack
  bool go(String path);

  /// this method is used to push new routes on screen with data as Extra
  bool pushNamedWithExtra({required String path, required NavigationData navigationData});

  /// this is used to pop screen from route stack
  bool popFromRoute();
}

@Singleton(as: Navigation)
class NavigationImpl implements Navigation {
  @override
  bool go(String path) {
    AppRouter.rootNavigatorKey.currentContext!.go(path);
    return true;
  }

  @override
  bool popFromRoute() {
    AppRouter.rootNavigatorKey.currentContext!.pop();
    return true;
  }

  @override
  bool pushNamedWithExtra({required String path, required NavigationData navigationData}) {
    AppRouter.rootNavigatorKey.currentContext!.pushNamed(path, extra: navigationData);
    return true;
  }
}

abstract class NavigationData extends Object {
  Map<String, dynamic> toJson();
}
