part of 'index.dart';

class HomeScreen extends StatelessWidget {
  const new({super.key});


  @override
  Widget build(BuildContext context) {
    var textTheme = Theme.of(context).textTheme;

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

                      ],
                    ),
                  ),
                ),
              ),
              MyButton(title: 'Select Word document', loading: false, onTap: () => {}),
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
