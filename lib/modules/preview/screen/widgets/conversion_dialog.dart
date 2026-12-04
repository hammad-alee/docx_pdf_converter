part of '../index.dart';

/// Shows the progress of the conversion, and then what the user can do with the PDF.
class ConversionDialog extends StatelessWidget {
  const ConversionDialog({super.key, required this.document});

  final PickedDocument document;

  Future<void> _download(BuildContext context, ConversionDone done) async {
    final isSaved = await context.read<ConversionProvider>().save(done);
    if (!isSaved || !context.mounted) return;
    sl<Navigation>().popFromRoute();
    MySnackBar(context).showMessage('PDF downloaded successfully');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ConversionProvider>();

    return AlertDialog(
      backgroundColor: R.palette.white,
      scrollable: true,
      content: SizedBox(
        width: 320,
        child: switch (provider.state) {
          // After cancelling, the dialog is idle for a moment while it fades out.
          ConversionIdle() => const _ProgressContent(percent: 0),
          ConversionRunning(:final percent) => _ProgressContent(percent: percent),
          final ConversionDone done => _DoneContent(
            done: done,
            onPreview: () => PdfViewerSheet.show(context, done.pdf),
            onShare: () => provider.share(done.pdf),
            onDownload: () => _download(context, done),
          ),
          ConversionFailed(:final message) => _FailedContent(message: message, onRetry: () => provider.convert(document)),
        },
      ),
    );
  }
}

class _ProgressContent extends StatelessWidget {
  const _ProgressContent({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final isSaving = percent == 100;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _DialogTitle('Converting to PDF'),
        Text(isSaving ? 'Saving the PDF…' : 'Creating pages… $percent%', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 16),
        // How long saving takes is unknown, so the bar only shows that it is busy.
        LinearProgressIndicator(value: isSaving ? null : percent / 100, color: R.palette.primary, backgroundColor: R.palette.primaryLight),
        const SizedBox(height: 24),
        const _CloseButton(title: 'Cancel'),
      ],
    );
  }
}

class _DoneContent extends StatelessWidget {
  const _DoneContent({required this.done, required this.onPreview, required this.onShare, required this.onDownload});

  final ConversionDone done;
  final VoidCallback onPreview;
  final VoidCallback onShare;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final pageCount = done.pdf.pageCount;
    final seconds = (done.duration.inMilliseconds / 1000).toStringAsFixed(1);
    final saveError = done.saveError;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check_circle_outline, size: 48, color: R.palette.success),
        const SizedBox(height: 12),
        const _DialogTitle('PDF ready'),
        Text('${pageCount == 1 ? '1 page' : '$pageCount pages'} in $seconds seconds', textAlign: TextAlign.center, style: textTheme.bodyLarge),
        if (saveError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              saveError,
              textAlign: TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(color: R.palette.red),
            ),
          ),
        const SizedBox(height: 24),
        MyButton(title: 'Preview', onTap: onPreview),
        MyButton(title: 'Share', onTap: onShare),
        MyButton(title: 'Download', onTap: onDownload),
        const _CloseButton(title: 'Close'),
      ],
    );
  }
}

class _FailedContent extends StatelessWidget {
  const _FailedContent({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.error_outline, size: 48, color: R.palette.red),
        const SizedBox(height: 12),
        const _DialogTitle('Conversion failed'),
        Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 24),
        MyButton(title: 'Try again', onTap: onRetry),
        const _CloseButton(title: 'Close'),
      ],
    );
  }
}

class _DialogTitle extends StatelessWidget {
  const _DialogTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.displayLarge),
  );
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) =>
      MyButton(title: title, bottomMargin: 0, bgColor: R.palette.white, titleColor: R.palette.primary, borderColor: R.palette.primary, onTap: () => sl<Navigation>().popFromRoute());
}
