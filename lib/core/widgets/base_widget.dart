import 'package:material_ui/material_ui.dart';

class Background extends StatelessWidget {
  const Background({super.key, this.bgColor, this.appBar, this.scafoldKey, required this.child, this.bottomNavigationBar});

  final Color? bgColor;
  final PreferredSizeWidget? appBar;
  final Widget child;
  final GlobalKey<ScaffoldState>? scafoldKey;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scafoldKey,
      bottomNavigationBar: bottomNavigationBar,
      resizeToAvoidBottomInset: true,
      backgroundColor: bgColor ?? Theme.of(context).colorScheme.surface,
      appBar: appBar,
      body: child,
    );
  }
}
