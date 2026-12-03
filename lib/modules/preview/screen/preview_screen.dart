part of 'index.dart';

class PreviewScreen extends StatelessWidget {
  const new({super.key, required this.navigationData});

  final PreviewNavigationData navigationData;

  @override
  Widget build(BuildContext context) {
    var textTheme = Theme.of(context).textTheme;
    return Background(
      appBar: AppBar(
        leading: BackButton(color: R.palette.primary),
        title: Text(navigationData.pickedDocument.name),
        titleTextStyle: textTheme.bodyMedium?.copyWith(fontSize: 14),
      ),
      bottomNavigationBar: SafeArea(
        child: MyButton(horizontalMargin: 20, title: 'Convert to PDF', loading: false, onTap: () => {}),
      ),
      child: Container(),
    );
  }
}
