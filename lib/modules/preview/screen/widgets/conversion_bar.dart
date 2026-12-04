part of '../index.dart';

/// The button below the document. It converts the document, or reopens the result if that is done.
class ConversionBar extends StatelessWidget {
  const ConversionBar({super.key, required this.document});

  final PickedDocument document;

  Future<void> _openDialog(BuildContext context) async {
    final provider = context.read<ConversionProvider>();
    if (provider.state is! ConversionDone) provider.convert(document);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      // The dialog is not below this screen in the widget tree, so it has to be given the provider.
      builder: (_) => ChangeNotifierProvider.value(
        value: provider,
        child: ConversionDialog(document: document),
      ),
    );

    // Closing the dialog, also with the back button, stops a conversion that is still running.
    provider.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final canConvert = context.select<PreviewProvider, bool>((provider) => provider.state is PreviewReady);
    final isDone = context.select<ConversionProvider, bool>((provider) => provider.state is ConversionDone);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(left: 20, top: 10, right: 20),
        child: MyButton(title: isDone ? 'View PDF' : 'Convert to PDF', disableButton: !canConvert, onTap: () => _openDialog(context)),
      ),
    );
  }
}
