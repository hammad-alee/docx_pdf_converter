import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:material_ui/material_ui.dart';

class Background extends StatelessWidget {
  const Background({super.key, this.bgColor, this.appBar, this.scafoldKey, this.resizeToAvoidBottomInset, required this.child, this.bottomNavigationBar, this.isShowLoading = false});

  final Color? bgColor;
  final PreferredSizeWidget? appBar;
  final Widget child;
  final GlobalKey<ScaffoldState>? scafoldKey;
  final bool? resizeToAvoidBottomInset;
  final Widget? bottomNavigationBar;
  final bool isShowLoading;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scafoldKey,
      bottomNavigationBar: bottomNavigationBar,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset ?? true,
      backgroundColor: bgColor ?? Theme.of(context).colorScheme.surface,
      appBar: appBar,
      body: Stack(
        alignment: Alignment.center,
        children: [
          child,
          if (isShowLoading) ...[const MyProgressBarIndicator()],
        ],
      ),
    );
  }
}

class MyProgressBarIndicator extends StatelessWidget {
  const MyProgressBarIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: R.palette.blackColor.withValues(alpha: 0.5),
      body: Align(
        alignment: Alignment.center,
        child: Container(
          padding: EdgeInsets.all(20),
          height: 80,
          width: 200,
          decoration: BoxDecoration(
            color: R.palette.white,
            borderRadius: BorderRadius.circular(3),
            boxShadow: [BoxShadow(color: R.palette.lightGrey.withValues(alpha: .4), blurRadius: 3, spreadRadius: 1)],
          ),
          child: Row(
            children: [
              CircularProgressIndicator(color: R.palette.primary),
              SizedBox(width: 15),
              Text(
                'Loading...',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14, fontWeight: FontWeight.w400, height: 1.2, color: R.palette.lightGrey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
