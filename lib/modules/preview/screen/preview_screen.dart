part of 'index.dart';

class PreviewScreen extends StatelessWidget {
  const new({super.key, required this.navigationData});

  final PreviewNavigationData navigationData;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final state = context.watch<PreviewProvider>().state;

    return Background(
      appBar: AppBar(
        leading: BackButton(color: R.palette.primary),
        title: Text(navigationData.pickedDocument.name),
        titleTextStyle: textTheme.bodyMedium?.copyWith(fontSize: 14),
      ),
      bottomNavigationBar: SafeArea(
        child: MyButton(horizontalMargin: 20, title: 'Convert to PDF', disableButton: state is! PreviewReady, onTap: () {}),
      ),
      child: switch (state) {
        PreviewLoading() => CircularProgressIndicator(color: R.palette.primary),
        PreviewReady(:final content) when !content.hasText => _message(
          'This document has no text to preview.',
          textTheme.bodyLarge,
        ),
        PreviewReady(:final content) => DocumentTextView(content: content),
        PreviewFailed(:final message) => _message(message, textTheme.bodyLarge?.copyWith(color: R.palette.red)),
      },
    );
  }

  Widget _message(String text, TextStyle? style) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(text, textAlign: TextAlign.center, style: style),
  );
}
