import 'package:docx_pdf_converter/core/utils/resource/r.dart';
import 'package:material_ui/material_ui.dart';

/// common widget for button
class MyButton extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  final bool disableButton;
  final bool loading;
  final double horizontalMargin;
  final double bottomMargin;
  final Color? bgColor;
  final Color? titleColor;
  final Color? borderColor;
  final bool enableBorder;
  final double? height;
  final double? width;
  final bool? isShowIcon;
  final String? assetName;
  final double? borderRadius;
  final double? titleSize;
  final Color? progressBarColor;

  const MyButton({
    super.key,
    this.disableButton = false,
    this.loading = false,
    required this.title,
    required this.onTap,
    this.bgColor,
    this.titleColor,
    this.borderColor,
    this.enableBorder = false,
    this.height,
    this.width,
    this.isShowIcon = false,
    this.assetName,
    this.borderRadius,
    this.titleSize,
    this.horizontalMargin = 0,
    this.bottomMargin = 10,
    this.progressBarColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: disableButton || loading ? null : onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: bottomMargin, left: horizontalMargin, right: horizontalMargin),
        height: height ?? 48,
        width: width ?? double.infinity,
        decoration: BoxDecoration(
          border: Border.all(color: disableButton ? R.palette.disabledColor : borderColor ?? Colors.transparent),
          borderRadius: BorderRadius.circular(borderRadius ?? 10),
          color: disableButton ? R.palette.disabledColor : bgColor ?? Theme.of(context).colorScheme.primary,
        ),
        alignment: Alignment.center,
        child: loading
            ? SizedBox(
                key: const Key('circularIndicator'),
                height: 24,
                width: 24,
                child: CircularProgressIndicator(color: progressBarColor ?? R.palette.white, strokeWidth: 2),
              )
            : Text(
                title,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: titleColor ?? R.palette.white, fontSize: titleSize ?? 16, fontWeight: FontWeight.w500),
              ),
      ),
    );
  }
}
