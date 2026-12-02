part of 'index.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
  late final Animation<double> _scale = Tween<double>(begin: 0.9, end: 1.1).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

  @override
  void initState() {
    super.initState();
    _controller.repeat(reverse: true);
    Future.delayed(const Duration(seconds: 2)).then((value) {
      if (mounted) sl<Navigation>().go(Routes.home);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Background(
      key: const Key('splash'),
      child: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisAlignment: .center,
          crossAxisAlignment: .center,
          children: [
            ScaleTransition(
              scale: _scale,
              child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset(R.assets.graphics.pngIcons.logo, height: 130)),
            ),
          ],
        ),
      ),
    );
  }
}
