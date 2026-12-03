part of '../index.dart';

/// Shows a PDF on top of the current screen.
class PdfViewerSheet extends StatelessWidget {
  const PdfViewerSheet({super.key});

  static Future<void> show(BuildContext context, PdfFile pdf) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Dragging down has to scroll the PDF, so it can't close the sheet as well.
    enableDrag: false,
    backgroundColor: R.palette.white,
    constraints: const BoxConstraints(),
    builder: (_) => ChangeNotifierProvider(
      create: (_) => PdfViewerProvider(pdf: pdf, renderPdfPageUseCase: sl<RenderPdfPageUseCase>()),
      child: const PdfViewerSheet(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PdfViewerProvider>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 20, top: 4, right: 8, bottom: 4),
          child: Row(
            children: [
              Expanded(child: Text('PDF preview', style: Theme.of(context).textTheme.displayLarge)),
              _button(icon: Icons.zoom_out, tooltip: 'Zoom out', onPressed: provider.canZoomOut ? provider.zoomOut : null),
              _button(icon: Icons.zoom_in, tooltip: 'Zoom in', onPressed: provider.canZoomIn ? provider.zoomIn : null),
              _button(icon: Icons.close, tooltip: 'Close', onPressed: () => sl<Navigation>().popFromRoute()),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: R.palette.skyBlue,
            child: LayoutBuilder(
              builder: (_, constraints) => _PdfPageList(pageCount: provider.pdf.pageCount, zoom: provider.zoom, viewportWidth: constraints.maxWidth),
            ),
          ),
        ),
      ],
    );
  }

  Widget _button({required IconData icon, required String tooltip, required VoidCallback? onPressed}) =>
      IconButton(icon: Icon(icon), tooltip: tooltip, color: R.palette.primary, disabledColor: R.palette.lightGrey, onPressed: onPressed);
}

/// The pages below each other. When zoomed in, they can also be scrolled sideways.
class _PdfPageList extends StatefulWidget {
  const _PdfPageList({required this.pageCount, required this.zoom, required this.viewportWidth});

  final int pageCount;
  final double zoom;
  final double viewportWidth;

  static const _pageSpacing = 12.0;
  static const _maxPageWidth = 700.0;

  /// The converter always creates A4 pages.
  static const _pageAspectRatio = 595 / 842;

  double get pageWidth => math.min(viewportWidth - 2 * _pageSpacing, _maxPageWidth) * zoom;

  /// All pages are equally high, so the position of any page is known without loading the ones before it.
  double get itemHeight => pageWidth / _pageAspectRatio + _pageSpacing;

  double get contentWidth => math.max(viewportWidth, pageWidth + 2 * _pageSpacing);

  @override
  State<_PdfPageList> createState() => _PdfPageListState();
}

class _PdfPageListState extends State<_PdfPageList> {
  final _vertical = ScrollController();
  final _horizontal = ScrollController();

  @override
  void didUpdateWidget(_PdfPageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemHeight == widget.itemHeight && oldWidget.contentWidth == widget.contentWidth) return;

    // Pages have a new size after zooming or turning the device. Stay at the same place in the document.
    final position = _vertical.offset / oldWidget.itemHeight;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _vertical.jumpTo(math.min(position * widget.itemHeight, _vertical.position.maxScrollExtent));
      _horizontal.jumpTo(_horizontal.position.maxScrollExtent / 2);
    });
  }

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    super.dispose();
  }

  /// The page in the middle of the screen.
  int get _currentPage {
    if (!_vertical.hasClients || !_vertical.position.hasContentDimensions) return 1;
    final middle = _vertical.offset + _vertical.position.viewportDimension / 2;
    return (middle ~/ widget.itemHeight + 1).clamp(1, widget.pageCount);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scrollbar(
          controller: _vertical,
          interactive: true,
          // The list is inside the sideways scroll view, and only its own scrolling counts here.
          notificationPredicate: (notification) => notification.metrics.axis == Axis.vertical,
          child: SingleChildScrollView(
            controller: _horizontal,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: widget.contentWidth,
              child: ListView.builder(
                controller: _vertical,
                padding: const EdgeInsets.only(top: _PdfPageList._pageSpacing),
                itemCount: widget.pageCount,
                itemExtent: widget.itemHeight,
                itemBuilder: (_, index) => Center(
                  child: Container(
                    width: widget.pageWidth,
                    height: widget.itemHeight - _PdfPageList._pageSpacing,
                    color: R.palette.white,
                    child: _PdfPage(index: index, width: widget.pageWidth),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 12,
          child: ListenableBuilder(
            listenable: _vertical,
            builder: (_, _) => _PageLabel(page: _currentPage, pageCount: widget.pageCount),
          ),
        ),
      ],
    );
  }
}

/// One page, which is drawn when it comes into view.
class _PdfPage extends StatefulWidget {
  const _PdfPage({required this.index, required this.width});

  final int index;
  final double width;

  @override
  State<_PdfPage> createState() => _PdfPageState();
}

class _PdfPageState extends State<_PdfPage> {
  /// Keeps the images of large zoomed pages at a reasonable size in memory.
  static const _maxImageWidth = 2000;

  int? _imageWidth;
  Uint8List? _image;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadIfResized();
  }

  @override
  void didUpdateWidget(_PdfPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadIfResized();
  }

  void _loadIfResized() {
    final imageWidth = math.min((widget.width * MediaQuery.devicePixelRatioOf(context)).round(), _maxImageWidth);
    if (imageWidth == _imageWidth) return;
    _imageWidth = imageWidth;
    _load(imageWidth);
  }

  Future<void> _load(int imageWidth) async {
    // Wait until scrolling slows down, so pages that only fly past are never drawn.
    do {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (!mounted || imageWidth != _imageWidth) return;
    } while (Scrollable.recommendDeferredLoadingForContext(context));

    try {
      final image = await context.read<PdfViewerProvider>().renderPage(index: widget.index, width: imageWidth);
      if (_isCurrent(imageWidth)) setState(() => _image = image);
    } on PdfPageException catch (e) {
      if (_isCurrent(imageWidth)) setState(() => _error = e.message);
    }
  }

  /// False if the page is off screen or was resized since [imageWidth] was requested.
  bool _isCurrent(int imageWidth) => mounted && imageWidth == _imageWidth;

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final error = _error;

    if (image != null) {
      // While a sharper image loads after zooming, the old one stays visible.
      return Image.memory(image, fit: BoxFit.fill, gaplessPlayback: true, semanticLabel: 'Page ${widget.index + 1}');
    }
    return Center(
      child: error == null
          ? CircularProgressIndicator(color: R.palette.primary)
          : Text(
              error,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: R.palette.red),
            ),
    );
  }
}
