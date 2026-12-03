part of '../index.dart';

/// Shows the text of a document, and which page the user has scrolled to.
class DocumentTextView extends StatefulWidget {
  const DocumentTextView({super.key, required this.content});

  final DocumentContent content;

  @override
  State<DocumentTextView> createState() => _DocumentTextViewState();
}

class _DocumentTextViewState extends State<DocumentTextView> {
  final _listKey = GlobalKey();

  /// A notifier, so scrolling rebuilds only the page label and not the text.
  late final ValueNotifier<int> _currentPage = ValueNotifier(widget.content.paragraphs.first.page);

  @override
  void dispose() {
    _currentPage.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    // Wait for the frame, so the list has laid out the paragraphs at the new position.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updateCurrentPage(metrics);
    });
    return false;
  }

  void _updateCurrentPage(ScrollMetrics metrics) {
    final pageCount = widget.content.pageCount;
    if (pageCount == null) return;

    // The last page may be too short to ever reach the top of the screen.
    final isAtEnd = metrics.pixels > 0 && metrics.extentAfter == 0;
    _currentPage.value = isAtEnd ? pageCount : widget.content.paragraphs[_firstVisibleIndex(metrics.pixels - 20)].page;
  }

  /// Finds the paragraph at the top of the screen. The list only keeps the paragraphs around
  /// the visible area, so this checks a handful of them however long the document is.
  int _firstVisibleIndex(double scrollOffset) {
    final list = _listKey.currentContext!.findRenderObject()! as RenderSliverList;
    var child = list.firstChild;
    var index = 0;
    while (child != null) {
      index = list.indexOf(child);
      if (list.childScrollOffset(child)! + child.size.height > scrollOffset) break;
      child = list.childAfter(child);
    }
    return index;
  }

  bool _startsNewPage(int index) {
    final paragraphs = widget.content.paragraphs;
    return index > 0 && paragraphs[index].page > paragraphs[index - 1].page;
  }

  @override
  Widget build(BuildContext context) {
    final paragraphs = widget.content.paragraphs;
    final pageCount = widget.content.pageCount;

    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList.builder(
                  key: _listKey,
                  itemCount: paragraphs.length,
                  itemBuilder: (context, index) {
                    final paragraph = _ParagraphText(paragraph: paragraphs[index]);
                    if (!_startsNewPage(index)) return paragraph;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PageDivider(page: paragraphs[index].page),
                        paragraph,
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        if (pageCount != null)
          Positioned(
            right: 16,
            bottom: 12,
            child: ValueListenableBuilder(
              valueListenable: _currentPage,
              builder: (context, page, _) => _PageLabel(page: page, pageCount: pageCount),
            ),
          ),
      ],
    );
  }
}

class _ParagraphText extends StatelessWidget {
  const _ParagraphText({required this.paragraph});

  final DocumentParagraph paragraph;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final style = switch (paragraph.headingLevel) {
      null => textTheme.bodyLarge,
      1 => textTheme.displayLarge,
      _ => textTheme.bodyLarge?.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            for (final run in paragraph.runs)
              TextSpan(
                text: run.text,
                style: TextStyle(fontWeight: run.bold ? FontWeight.w700 : null, fontStyle: run.italic ? FontStyle.italic : null),
              ),
          ],
        ),
      ),
    );
  }
}

/// Marks where a new page starts.
class _PageDivider extends StatelessWidget {
  const _PageDivider({required this.page});

  final int page;

  @override
  Widget build(BuildContext context) {
    final line = Expanded(child: Divider(color: R.palette.lightGrey));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          line,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('Page $page', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 12)),
          ),
          line,
        ],
      ),
    );
  }
}

class _PageLabel extends StatelessWidget {
  const _PageLabel({required this.page, required this.pageCount});

  final int page;
  final int pageCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: R.palette.blackColor.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(16)),
      child: Text('Page $page of $pageCount', style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 12)),
    );
  }
}
