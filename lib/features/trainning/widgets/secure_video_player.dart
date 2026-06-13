import 'dart:async';
import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mentor_her/core/platform/secure_embed_stub.dart'
    if (dart.library.html) 'package:mentor_her/core/platform/secure_embed_web.dart';
import 'package:mentor_her/core/theme/app_colors.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';

typedef VideoCompletedCallback =
    Future<void> Function({
      int? positionSeconds,
      int? durationSeconds,
      int? timeSpentSeconds,
    });

class SecureVideoPlayer extends StatefulWidget {
  const SecureVideoPlayer({
    required this.title,
    required this.onCompleted,
    this.controller,
    this.embedUrl,
    this.estimatedDurationSeconds = 600,
    this.isFullscreen = false,
    super.key,
  }) : assert(
         controller != null || embedUrl != null,
         'A video controller or embed URL is required.',
       );

  final String title;
  final VideoPlayerController? controller;
  final String? embedUrl;
  final int estimatedDurationSeconds;
  final VideoCompletedCallback onCompleted;
  final bool isFullscreen;

  bool get isEmbed => embedUrl != null;

  @override
  State<SecureVideoPlayer> createState() => _SecureVideoPlayerState();
}

class _SecureVideoPlayerState extends State<SecureVideoPlayer> {
  WebViewController? _webViewController;
  String? _webIframeViewType;
  DateTime _openedAt = DateTime.now();
  Timer? _embedCompletionFallbackTimer;
  bool _completed = false;
  bool _embedReady = false;
  Duration _embedDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _attachVideoListener();
    if (widget.isEmbed) {
      _initWebView();
    }
  }

  @override
  void didUpdateWidget(covariant SecureVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onVideoChanged);
      _attachVideoListener();
    }
    if (oldWidget.embedUrl != widget.embedUrl && widget.isEmbed) {
      _initWebView();
    }
  }

  @override
  void dispose() {
    _embedCompletionFallbackTimer?.cancel();
    widget.controller?.removeListener(_onVideoChanged);
    super.dispose();
  }

  void _attachVideoListener() {
    widget.controller?.addListener(_onVideoChanged);
  }

  void _onVideoChanged() {
    if (!mounted) return;
    final controller = widget.controller;
    if (controller == null || !controller.value.isInitialized) return;
    final position = controller.value.position;
    final duration = controller.value.duration;
    if (duration.inMilliseconds > 0 &&
        _hasReachedCompletionThreshold(position, duration)) {
      unawaited(
        _complete(
          positionSeconds: position.inSeconds,
          durationSeconds: duration.inSeconds,
        ),
      );
    }
  }

  void _initWebView() {
    final embedUrl = widget.embedUrl;
    if (embedUrl == null || embedUrl.isEmpty) return;
    _openedAt = DateTime.now();
    _completed = false;
    _embedCompletionFallbackTimer?.cancel();
    _embedCompletionFallbackTimer = Timer(_embedFallbackCompletionDelay(), () {
      if (!mounted || _completed) return;
      unawaited(
        _complete(
          positionSeconds: widget.estimatedDurationSeconds,
          durationSeconds: widget.estimatedDurationSeconds,
        ),
      );
    });
    if (kIsWeb) {
      _webIframeViewType = registerSecureIframe(
        url: _uniqueUrl(embedUrl),
        title: widget.title,
      );
      _embedReady = true;
      return;
    }
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..addJavaScriptChannel(
        'MentorHerPlayer',
        onMessageReceived: _handlePlayerMessage,
      )
      ..setNavigationDelegate(
        NavigationDelegate(onNavigationRequest: _allowEmbedNavigation),
      );
    unawaited(controller.loadHtmlString(_playerHtml(embedUrl)));
    _webViewController = controller;
  }

  NavigationDecision _allowEmbedNavigation(NavigationRequest request) {
    final source = Uri.tryParse(widget.embedUrl ?? '');
    final requested = Uri.tryParse(request.url);
    if (requested == null) return NavigationDecision.prevent;
    final host = requested.host.toLowerCase();
    final sourceHost = source?.host.toLowerCase();
    final allowed =
        host.isEmpty ||
        host == sourceHost ||
        host.endsWith('mediadelivery.net') ||
        host.endsWith('b-cdn.net') ||
        host.endsWith('bunnycdn.com');
    return allowed ? NavigationDecision.navigate : NavigationDecision.prevent;
  }

  void _handlePlayerMessage(JavaScriptMessage message) {
    try {
      final payload = jsonDecode(message.message) as Map<String, dynamic>;
      final event = payload['event'] as String? ?? '';
      if (event == 'ready') {
        setState(() => _embedReady = true);
        return;
      }
      if (event == 'play') {
        return;
      }
      if (event == 'pause') {
        return;
      }
      if (event == 'timeupdate') {
        final seconds = (payload['seconds'] as num?)?.toDouble() ?? 0;
        final duration = (payload['duration'] as num?)?.toDouble() ?? 0;
        setState(() {
          _embedDuration = Duration(milliseconds: (duration * 1000).round());
        });
        if (duration > 0 && seconds >= duration * 0.9) {
          unawaited(
            _complete(
              positionSeconds: seconds.round(),
              durationSeconds: duration.round(),
            ),
          );
        }
        return;
      }
      if (event == 'ended') {
        unawaited(
          _complete(
            positionSeconds: _embedDuration.inSeconds > 0
                ? _embedDuration.inSeconds
                : widget.estimatedDurationSeconds,
            durationSeconds: _embedDuration.inSeconds > 0
                ? _embedDuration.inSeconds
                : widget.estimatedDurationSeconds,
          ),
        );
      }
    } catch (_) {
      // Ignore malformed messages from the embedded player.
    }
  }

  Future<void> _complete({int? positionSeconds, int? durationSeconds}) async {
    if (_completed) return;
    _completed = true;
    _embedCompletionFallbackTimer?.cancel();
    await widget.onCompleted(
      positionSeconds: positionSeconds,
      durationSeconds: durationSeconds,
      timeSpentSeconds: _elapsedSeconds(minimum: 10),
    );
  }

  bool _hasReachedCompletionThreshold(Duration position, Duration duration) {
    if (duration.inMilliseconds <= 0) return false;
    return position.inMilliseconds >= duration.inMilliseconds * 0.9;
  }

  int _elapsedSeconds({int minimum = 1}) {
    final elapsed = DateTime.now().difference(_openedAt).inSeconds;
    return elapsed < minimum ? minimum : elapsed;
  }

  Duration _embedFallbackCompletionDelay() {
    final estimated = widget.estimatedDurationSeconds;
    final thresholdSeconds = (estimated * 0.9).round();
    final boundedSeconds = thresholdSeconds.clamp(45, 180);
    return Duration(seconds: boundedSeconds);
  }

  @override
  Widget build(BuildContext context) {
    final body = widget.isEmbed ? _buildEmbedPlayer() : _buildDirectPlayer();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(widget.isFullscreen ? 0 : 24),
        border: widget.isFullscreen
            ? null
            : Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.isFullscreen ? 0 : 20),
        child: body,
      ),
    );
  }

  Widget _buildDirectPlayer() {
    final controller = widget.controller;
    if (controller == null || !controller.value.isInitialized) {
      return _PlayerMessage(message: tr('training.module_video_init_error'));
    }

    return AspectRatio(
      aspectRatio: widget.isFullscreen
          ? MediaQuery.of(context).size.aspectRatio
          : controller.value.aspectRatio == 0
          ? 16 / 9
          : controller.value.aspectRatio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: Colors.black,
            child: Center(child: VideoPlayer(controller)),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: _FullscreenButton(
              isFullscreen: widget.isFullscreen,
              onPressed: widget.isFullscreen
                  ? _closeFullscreen
                  : _openFullscreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmbedPlayer() {
    if (kIsWeb) {
      final viewType = _webIframeViewType;
      if (viewType == null || viewType.isEmpty) {
        return _PlayerMessage(message: tr('training.module_video_init_error'));
      }
      return AspectRatio(
        aspectRatio: widget.isFullscreen
            ? MediaQuery.of(context).size.aspectRatio
            : 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: Colors.black,
              child: buildSecureIframeView(viewType),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: _FullscreenButton(
                isFullscreen: widget.isFullscreen,
                onPressed: widget.isFullscreen
                    ? _closeFullscreen
                    : _openFullscreen,
              ),
            ),
          ],
        ),
      );
    }
    final controller = _webViewController;
    if (controller == null) {
      return _PlayerMessage(message: tr('training.module_video_init_error'));
    }
    return AspectRatio(
      aspectRatio: widget.isFullscreen
          ? MediaQuery.of(context).size.aspectRatio
          : 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: Colors.black,
            child: WebViewWidget(controller: controller),
          ),
          if (!_embedReady)
            const ColoredBox(
              color: Colors.black54,
              child: Center(child: CircularProgressIndicator()),
            ),
          Positioned(
            top: 10,
            right: 10,
            child: _FullscreenButton(
              isFullscreen: widget.isFullscreen,
              onPressed: widget.isFullscreen
                  ? _closeFullscreen
                  : _openFullscreen,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openFullscreen() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: SecureVideoPlayer(
              title: widget.title,
              controller: widget.controller,
              embedUrl: widget.embedUrl,
              estimatedDurationSeconds: widget.estimatedDurationSeconds,
              onCompleted: widget.onCompleted,
              isFullscreen: true,
            ),
          ),
        ),
      ),
    );
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  void _closeFullscreen() {
    Navigator.of(context).maybePop();
  }

  String _playerHtml(String rawUrl) {
    final source = const HtmlEscape().convert(_uniqueUrl(rawUrl));
    return '''
<!doctype html>
<html>
  <head>
    <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
    <style>
      html, body { margin: 0; padding: 0; width: 100%; height: 100%; background: #050505; overflow: hidden; }
      iframe { border: 0; width: 100%; height: 100%; display: block; background: #050505; }
    </style>
    <script src="https://assets.mediadelivery.net/playerjs/playerjs-latest.min.js"></script>
  </head>
  <body>
    <iframe id="mentorher-player" src="$source" allow="autoplay; fullscreen; picture-in-picture" allowfullscreen></iframe>
    <script>
      const iframe = document.getElementById('mentorher-player');
      const player = new playerjs.Player(iframe);
      let lastTime = 0;
      let lastDuration = 0;
      let poller = null;
      function post(event, data) {
        MentorHerPlayer.postMessage(JSON.stringify(Object.assign({event: event}, data || {})));
      }
      function postProgress() {
        try {
          player.getCurrentTime(function(seconds) {
            lastTime = Number(seconds || lastTime || 0);
            player.getDuration(function(duration) {
              lastDuration = Number(duration || lastDuration || 0);
              post('timeupdate', {seconds: lastTime, duration: lastDuration});
            });
          });
        } catch (error) {
          post('error', {message: String(error || '')});
        }
      }
      function ensurePolling() {
        if (poller) return;
        poller = setInterval(postProgress, 2000);
      }
      player.on('ready', function() {
        post('ready');
        postProgress();
        ensurePolling();
      });
      player.on('play', function() { post('play'); ensurePolling(); });
      player.on('pause', function() { post('pause'); postProgress(); });
      player.on('timeupdate', function(data) {
        lastTime = data && data.seconds ? data.seconds : 0;
        lastDuration = data && data.duration ? data.duration : lastDuration;
        post('timeupdate', {seconds: lastTime, duration: lastDuration});
      });
      player.on('ended', function() { postProgress(); post('ended'); });
      player.on('error', function(error) { post('error', {message: String(error || '')}); });
    </script>
  </body>
</html>
''';
  }

  String _uniqueUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null) return rawUrl;
    final updated = Map<String, String>.from(uri.queryParameters)
      ..['_mh'] = DateTime.now().millisecondsSinceEpoch.toString();
    return uri.replace(queryParameters: updated).toString();
  }
}

class _FullscreenButton extends StatelessWidget {
  const _FullscreenButton({
    required this.isFullscreen,
    required this.onPressed,
  });

  final bool isFullscreen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: 0.42),
      borderRadius: BorderRadius.circular(999),
    ),
    child: IconButton(
      tooltip: tr('training.video_fullscreen'),
      onPressed: onPressed,
      color: Colors.white,
      icon: Icon(
        isFullscreen ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded,
      ),
    ),
  );
}

class _PlayerMessage extends StatelessWidget {
  const _PlayerMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 16 / 9,
    child: ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      ),
    ),
  );
}
