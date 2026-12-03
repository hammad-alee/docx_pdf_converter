part of 'index.dart';

class HomeScreen extends StatelessWidget {
  const new({super.key});

  Future<void> _pickDocument(BuildContext context) async {
    final document = await context.read<DocumentProvider>().pickDocument();
    if (document == null || !context.mounted) return;
    MySnackBar(context).showMessage('File ${document.name} selected');
    sl<Navigation>().pushNamedWithExtra(
      path: Routes.preview,
      navigationData: PreviewNavigationData(
        pickedDocument: PickedDocument(name: document.name, path: document.path),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final state = context.watch<DocumentProvider>().state;

    return Background(
      appBar: AppBar(),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(color: R.palette.primaryLight, shape: BoxShape.circle),
                          child: Icon(Icons.description_outlined, size: 56, color: R.palette.primary),
                        ),
                        const SizedBox(height: 24),
                        Text('Convert Word to PDF', textAlign: TextAlign.center, style: textTheme.displayLarge),
                        const SizedBox(height: 8),
                        Text('Select a Word document from your device, check its content, then convert it to a PDF.', textAlign: TextAlign.center, style: textTheme.bodyLarge),
                        const SizedBox(height: 24),
                        switch (state) {
                          DocumentInitial() || DocumentPicking() => const SizedBox.shrink(),
                          DocumentPicked(:final document) => Text(document.name, textAlign: TextAlign.center, style: textTheme.titleLarge),
                          DocumentPickFailed(:final message) => Text(
                            message,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyLarge?.copyWith(color: R.palette.red),
                          ),
                        },
                      ],
                    ),
                  ),
                ),
              ),
              MyButton(title: 'Select Word document', loading: state is DocumentPicking, onTap: () => _pickDocument(context)),
              Text(
                'Supported format: .docx',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(fontSize: 12, color: R.palette.lightGrey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
