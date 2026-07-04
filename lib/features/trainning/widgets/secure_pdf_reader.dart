import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:mentor_her/core/platform/secure_embed_stub.dart'
    if (dart.library.html) 'package:mentor_her/core/platform/secure_embed_web.dart';
import 'package:mentor_her/core/theme/app_colors.dart';

typedef PdfPageChangedCallback =
    void Function({
      required int pageNumber,
      required int totalPages,
      required List<int> pagesViewed,
    });

class SecurePdfReader extends StatefulWidget {
  const SecurePdfReader({
    required this.title,
    required this.onPageChanged,
    this.filePath,
    this.sourceUrl,
    this.height = 640,
    this.initialPage = 0,
    this.isFullscreen = false,
    super.key,
  }) : assert(
         filePath != null || sourceUrl != null,
         'A local file path or source URL is required.',
       );

  final String? filePath;
  final String? sourceUrl;
  final String title;
  final double height;
  final int initialPage;
  final bool isFullscreen;
  final PdfPageChangedCallback onPageChanged;

  @override
  State<SecurePdfReader> createState() => _SecurePdfReaderState();
}

class _SecurePdfReaderState extends State<SecurePdfReader> {
  PDFViewController? _controller;
  final Set<int> _pagesViewed = <int>{};
  String? _webViewType;
  int _currentPage = 1;
  int _totalPages = 0;
  bool _horizontal = false;
  bool _nightMode = false;
  bool _pageSnap = true;
  FitPolicy _fitPolicy = FitPolicy.WIDTH;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage + 1;
    _registerWebPdfView();
  }

  @override
  void didUpdateWidget(covariant SecurePdfReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceUrl != widget.sourceUrl) {
      _registerWebPdfView();
    }
  }

  void _registerWebPdfView() {
    final sourceUrl = widget.sourceUrl;
    if (!kIsWeb || sourceUrl == null || sourceUrl.isEmpty) return;
    _webViewType = registerSecureIframe(
      url: _pdfViewerUrl(sourceUrl),
      title: widget.title,
      backgroundColor: '#ffffff',
      sandbox: false,
    );
  }

  String _pdfViewerUrl(String sourceUrl) {
    final uri = Uri.tryParse(sourceUrl);
    if (uri == null) {
      return '$sourceUrl#toolbar=0&navpanes=0&scrollbar=0';
    }
    return uri.replace(fragment: 'toolbar=0&navpanes=0&scrollbar=0').toString();
  }

  @override
  Widget build(BuildContext context) {
    final container = DecoratedBox(
      decoration: BoxDecoration(
        color: _nightMode ? Colors.black : AppColors.surface,
        borderRadius: BorderRadius.circular(widget.isFullscreen ? 0 : 24),
        border: widget.isFullscreen
            ? null
            : Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.isFullscreen ? 0 : 20),
        child: Column(
          children: [
            _buildToolbar(context),
            Expanded(child: kIsWeb ? _buildWebPdfView() : _buildPdfView()),
            _buildFooter(context),
          ],
        ),
      ),
    );

    if (widget.isFullscreen) {
      return container;
    }

    return SizedBox(
      width: double.infinity,
      height: widget.height,
      child: container,
    );
  }

  Widget _buildPdfView() {
    final filePath = widget.filePath;
    if (filePath == null || filePath.isEmpty) {
      return Center(child: Text(tr('training.pdf_open_failed')));
    }
    return PDFView(
      key: ValueKey(
        '$filePath-$_horizontal-$_nightMode-$_pageSnap-$_fitPolicy',
      ),
      filePath: filePath,
      defaultPage: (_currentPage - 1).clamp(0, 100000).toInt(),
      swipeHorizontal: _horizontal,
      pageSnap: _pageSnap,
      fitPolicy: _fitPolicy,
      nightMode: _nightMode,
      preventLinkNavigation: true,
      onViewCreated: (controller) => _controller = controller,
      onRender: (pages) {
        if (!mounted) return;
        setState(() {
          _totalPages = pages ?? 0;
          _pagesViewed.add(_currentPage);
        });
        _emitPageChanged();
      },
      onPageChanged: (page, total) {
        if (!mounted || page == null) return;
        setState(() {
          _currentPage = page + 1;
          _totalPages = total ?? _totalPages;
          _pagesViewed.add(_currentPage);
        });
        _emitPageChanged();
      },
      onError: (_) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('training.pdf_open_failed'))));
      },
      onPageError: (page, error) {
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(tr('training.pdf_page_error'))));
      },
    );
  }

  Widget _buildWebPdfView() {
    final viewType = _webViewType;
    if (viewType == null || viewType.isEmpty) {
      return Center(child: Text(tr('training.pdf_open_failed')));
    }
    return buildSecureIframeView(viewType);
  }

  Widget _buildToolbar(BuildContext context) => Container(
    color: _nightMode ? const Color(0xFF121212) : AppColors.surface,
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 390;
        return Row(
          children: [
            if (!compact)
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _nightMode ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              )
            else
              const Spacer(),
            IconButton(
              tooltip: tr('training.pdf_previous_page'),
              onPressed: _currentPage > 1
                  ? () => _goToPage(_currentPage - 2)
                  : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Flexible(
              flex: 0,
              child: _PageIndicator(
                currentPage: _currentPage,
                totalPages: _totalPages,
                nightMode: _nightMode,
                onTap: _openPageJumpDialog,
              ),
            ),
            IconButton(
              tooltip: tr('training.pdf_next_page'),
              onPressed: _totalPages == 0 || _currentPage < _totalPages
                  ? () => _goToPage(_currentPage)
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
            PopupMenuButton<_PdfAction>(
              tooltip: tr('training.pdf_options'),
              onSelected: _handleAction,
              itemBuilder: (context) => [
                PopupMenuItem<_PdfAction>(
                  value: _PdfAction.toggleDirection,
                  child: Text(
                    _horizontal
                        ? tr('training.pdf_vertical_mode')
                        : tr('training.pdf_horizontal_mode'),
                  ),
                ),
                PopupMenuItem<_PdfAction>(
                  value: _PdfAction.toggleNight,
                  child: Text(
                    _nightMode
                        ? tr('training.pdf_light_mode')
                        : tr('training.pdf_night_mode'),
                  ),
                ),
                PopupMenuItem<_PdfAction>(
                  value: _PdfAction.toggleSnap,
                  child: Text(
                    _pageSnap
                        ? tr('training.pdf_free_scroll')
                        : tr('training.pdf_snap_pages'),
                  ),
                ),
                PopupMenuItem<_PdfAction>(
                  value: _PdfAction.fitWidth,
                  child: Text(tr('training.pdf_fit_width')),
                ),
                PopupMenuItem<_PdfAction>(
                  value: _PdfAction.fitHeight,
                  child: Text(tr('training.pdf_fit_height')),
                ),
                PopupMenuItem<_PdfAction>(
                  value: _PdfAction.fitPage,
                  child: Text(tr('training.pdf_fit_page')),
                ),
              ],
            ),
            IconButton(
              tooltip: tr('training.pdf_fullscreen'),
              onPressed: widget.isFullscreen
                  ? _closeFullscreen
                  : _openFullscreen,
              icon: Icon(
                widget.isFullscreen
                    ? Icons.fullscreen_exit_rounded
                    : Icons.fullscreen_rounded,
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget _buildFooter(BuildContext context) {
    final progress = _totalPages <= 0 ? 0.0 : _currentPage / _totalPages;
    return Container(
      color: _nightMode ? const Color(0xFF121212) : AppColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LinearProgressIndicator(value: progress.clamp(0, 1)),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: _nightMode ? Colors.white70 : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  tr('training.pdf_secure_caption'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _nightMode
                        ? Colors.white70
                        : AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _emitPageChanged() {
    if (_totalPages <= 0) return;
    widget.onPageChanged(
      pageNumber: _currentPage,
      totalPages: _totalPages,
      pagesViewed: _pagesViewed.toList()..sort(),
    );
  }

  Future<void> _goToPage(int zeroBasedPage) async {
    final maxPage = _totalPages <= 0 ? zeroBasedPage : _totalPages - 1;
    await _controller?.setPage(zeroBasedPage.clamp(0, maxPage).toInt());
  }

  Future<void> _openPageJumpDialog() async {
    final textController = TextEditingController(text: '$_currentPage');
    final page = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('training.pdf_jump_to_page')),
        content: TextField(
          controller: textController,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: InputDecoration(
            hintText: tr('training.pdf_page_number_hint'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(tr('common.cancel')),
          ),
          FilledButton(
            onPressed: () {
              final page = int.tryParse(textController.text.trim());
              Navigator.of(context).pop(page);
            },
            child: Text(tr('training.pdf_go')),
          ),
        ],
      ),
    );
    textController.dispose();
    if (page == null) return;
    await _goToPage(page - 1);
  }

  void _handleAction(_PdfAction action) {
    setState(() {
      switch (action) {
        case _PdfAction.toggleDirection:
          _horizontal = !_horizontal;
          break;
        case _PdfAction.toggleNight:
          _nightMode = !_nightMode;
          break;
        case _PdfAction.toggleSnap:
          _pageSnap = !_pageSnap;
          break;
        case _PdfAction.fitWidth:
          _fitPolicy = FitPolicy.WIDTH;
          break;
        case _PdfAction.fitHeight:
          _fitPolicy = FitPolicy.HEIGHT;
          break;
        case _PdfAction.fitPage:
          _fitPolicy = FitPolicy.BOTH;
          break;
      }
    });
  }

  Future<void> _openFullscreen() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: SecurePdfReader(
              filePath: widget.filePath,
              sourceUrl: widget.sourceUrl,
              title: widget.title,
              initialPage: _currentPage - 1,
              isFullscreen: true,
              onPageChanged: widget.onPageChanged,
            ),
          ),
        ),
      ),
    );
  }

  void _closeFullscreen() {
    Navigator.of(context).maybePop();
  }
}

enum _PdfAction {
  toggleDirection,
  toggleNight,
  toggleSnap,
  fitWidth,
  fitHeight,
  fitPage,
}

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({
    required this.currentPage,
    required this.totalPages,
    required this.nightMode,
    required this.onTap,
  });

  final int currentPage;
  final int totalPages;
  final bool nightMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(999),
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minWidth: 72),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: nightMode ? Colors.white10 : AppColors.surfaceTint,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: Text(
        totalPages <= 0 ? '$currentPage / ...' : '$currentPage / $totalPages',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: nightMode ? Colors.white : AppColors.textPrimary,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}
