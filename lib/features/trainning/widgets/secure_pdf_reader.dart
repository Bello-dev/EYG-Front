import 'dart:async';
import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mentor_her/core/platform/secure_embed_stub.dart'
    if (dart.library.html) 'package:mentor_her/core/platform/secure_embed_web.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
  });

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
  final Set<int> _pagesViewed = <int>{1};
  String? _webViewType;
  WebViewController? _webViewController;
  int _currentPage = 1;
  final int _totalPages = 1;
  bool _nightMode = false;
  bool _reachedEnd = false;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage + 1;
    _initViewer();
  }

  @override
  void didUpdateWidget(covariant SecurePdfReader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sourceUrl != widget.sourceUrl) {
      _reachedEnd = false;
      _initViewer();
    }
  }

  void _initViewer() {
    final sourceUrl = widget.sourceUrl;
    if (sourceUrl == null || sourceUrl.isEmpty) return;

    if (kIsWeb) {
      _webViewType = registerSecureIframe(
        url: _pdfViewerUrl(sourceUrl),
        title: widget.title,
        backgroundColor: '#ffffff',
        sandbox: false,
      );
      return;
    }

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_nightMode ? Colors.black : AppColors.surface)
      ..addJavaScriptChannel(
        'MentorHerPdf',
        onMessageReceived: _handlePdfMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _allowPdfNavigation,
          onPageFinished: (_) => _injectScrollTracking(),
        ),
      );
    unawaited(controller.loadRequest(Uri.parse(_pdfViewerUrl(sourceUrl))));
    _webViewController = controller;
  }

  NavigationDecision _allowPdfNavigation(NavigationRequest request) {
    final requested = Uri.tryParse(request.url);
    if (requested == null) return NavigationDecision.prevent;

    final scheme = requested.scheme.toLowerCase();
    if (scheme == 'javascript' || scheme == 'data' || scheme == 'file') {
      return NavigationDecision.prevent;
    }

    final source = Uri.tryParse(widget.sourceUrl ?? '');
    final host = requested.host.toLowerCase();
    final sourceHost = source?.host.toLowerCase() ?? '';
    final allowed =
        host.isEmpty ||
        host == sourceHost ||
        host.endsWith('educateyounggirls.org') ||
        host.endsWith('cloudflarestorage.com') ||
        host.endsWith('r2.dev');
    return allowed ? NavigationDecision.navigate : NavigationDecision.prevent;
  }

  Future<void> _injectScrollTracking() async {
    await _webViewController?.runJavaScript('''
      (function () {
        if (window.__mentorHerPdfScrollBound) return;
        window.__mentorHerPdfScrollBound = true;
        function notifyEnd() {
          if (window.MentorHerPdf) {
            window.MentorHerPdf.postMessage(JSON.stringify({ event: 'reachedEnd' }));
          }
        }
        window.addEventListener('scroll', function () {
          var doc = document.documentElement;
          if ((window.innerHeight + window.scrollY) >= doc.scrollHeight - 48) {
            notifyEnd();
          }
        }, { passive: true });
        setTimeout(notifyEnd, 1200);
      })();
    ''');
  }

  void _handlePdfMessage(JavaScriptMessage message) {
    try {
      final payload = jsonDecode(message.message) as Map<String, dynamic>;
      if (payload['event'] != 'reachedEnd' || _reachedEnd) return;
      _reachedEnd = true;
      if (!mounted) return;
      setState(() {
        _currentPage = _totalPages;
        _pagesViewed.add(_totalPages);
      });
      _emitPageChanged();
    } catch (_) {
      // Ignore malformed messages from the embedded viewer.
    }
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
            Expanded(child: _buildViewer()),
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

  Widget _buildViewer() {
    if (kIsWeb) {
      final viewType = _webViewType;
      if (viewType == null || viewType.isEmpty) {
        return Center(child: Text(tr('training.pdf_open_failed')));
      }
      return buildSecureIframeView(viewType);
    }

    final controller = _webViewController;
    if (controller == null) {
      return Center(child: Text(tr('training.pdf_open_failed')));
    }
    return WebViewWidget(controller: controller);
  }

  Widget _buildToolbar(BuildContext context) => Container(
    color: _nightMode ? const Color(0xFF121212) : AppColors.surface,
    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
    child: Row(
      children: [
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
        ),
        IconButton(
          tooltip: _nightMode
              ? tr('training.pdf_light_mode')
              : tr('training.pdf_night_mode'),
          onPressed: () {
            setState(() => _nightMode = !_nightMode);
            _initViewer();
          },
          icon: Icon(_nightMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
        ),
        IconButton(
          tooltip: tr('training.pdf_fullscreen'),
          onPressed: widget.isFullscreen ? _closeFullscreen : _openFullscreen,
          icon: Icon(
            widget.isFullscreen
                ? Icons.fullscreen_exit_rounded
                : Icons.fullscreen_rounded,
          ),
        ),
      ],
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
                    color: _nightMode ? Colors.white70 : AppColors.textSecondary,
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
    widget.onPageChanged(
      pageNumber: _currentPage,
      totalPages: _totalPages,
      pagesViewed: _pagesViewed.toList()..sort(),
    );
  }

  Future<void> _openFullscreen() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: SecurePdfReader(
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
