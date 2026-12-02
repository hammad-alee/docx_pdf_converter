part of 'index.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
  }

  double animatedOpacity = 1;

  @override
  Widget build(BuildContext context) {
    return Background(
      key: const Key('splash'),
      child: Column(mainAxisAlignment: .center, children: []),
    );
  }
}

