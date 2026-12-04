import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// A go_router page that fades in when it is opened and fades out when it is popped.
class FadeTransitionPage extends CustomTransitionPage<void> {
  FadeTransitionPage({required GoRouterState state, required super.child})
    : super(
        key: state.pageKey,
        name: state.name,
        transitionDuration: const Duration(milliseconds: 400),
        reverseTransitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(
          opacity: animation.drive(CurveTween(curve: Curves.easeInOut)),
          child: child,
        ),
      );
}
