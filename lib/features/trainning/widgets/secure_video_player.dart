import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:omundu/core/config/env_config.dart';
import 'package:omundu/core/logging/app_logger.dart';
import 'package:omundu/core/platform/secure_embed_stub.dart'
    if (dart.library.html) 'package:omundu/core/platform/secure_embed_web.dart';
import 'package:omundu/core/platform/system_bars.dart';
import 'package:omundu/core/theme/app_colors.dart';
import 'package:omundu/features/trainning/training_completion.dart';
import 'package:omundu/features/trainning/widgets/bunny_player_embed_html.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

typedef VideoCompletedCallback =
    Future<bool> Function({
      int? positionSeconds,
      int? durationSeconds,
      int? timeSpentSeconds,
    });

typedef VideoProgressCallback =
    void Function({
      required int positionSeconds,
      int? durationSeconds,
      required int timeSpentSeconds,
    });

/// Returns true when [requestUrl] is allowed for an embedded Bunny player.
bool isAllowedEmbedNavigation({
  required String? embedUrl,
  required String requestUrl,
}) {
  final source = Uri.tryParse(embedUrl ?? '');
  final requested = Uri.tryParse(requestUrl);
  if (requested == null) return false;

  final scheme = requested.scheme.toLowerCase();
  if (scheme == 'javascript' || scheme == 'data' || scheme == 'file') {
    return false;
  }

  final host = requested.host.toLowerCase();
  final sourceHost = source?.host.toLowerCase();
  return host.isEmpty ||
      host == sourceHost ||
      host.endsWith('mediadelivery.net') ||
      host.endsWith('b-cdn.net') ||
      host.endsWith('bunnycdn.com');
}

/// Chrome on iPhone is CriOS, but it still uses WebKit, same as Safari.
bool isIosWebKitUserAgent(
  String userAgent, {
  String platform = '',
  int maxTouchPoints = 0,
}) {
  if (RegExp('iPhone|iPad|iPod', caseSensitive: false).hasMatch(userAgent)) {
    return true;
  }
  return platform == 'MacIntel' && maxTouchPoints > 1;
}

/// Bunny can omit `ended` on iPhone. Accept a near-end progress event too.
bool shouldCompleteEmbedVideo({
  required String event,
  int seconds = 0,
  int duration = 0,
}) {
  if (event == 'ended') return seconds > 0 || duration > 0;
  if (event != 'timeupdate' || seconds <= 0 || duration <= 0) return false;
  return seconds >= (duration * TrainingCompletion.videoThresholdRatio).ceil();
}

class SecureVideoPlayer extends StatefulWidget {
  const SecureVideoPlayer({
    required this.title,
    required this.onCompleted,
    this.onProgress,
    this.controller,
    this.embedUrl,
    super.key,
  }) : assert(
         controller != null || embedUrl != null,
         'A video controller or embed URL is required.',
       );

  final String title;
  final VideoPlayerController? controller;
  final String? embedUrl;
  final VideoCompletedCallback onCompleted;
  final VideoProgressCallback? onProgress;

  bool get isEmbed => embedUrl != null;

  @override
  State<SecureVideoPlayer> createState() => _SecureVideoPlayerState();
}

class _SecureVideoPlayerState extends State<SecureVideoPlayer> {
  static const _appOrientations = <DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  static const _videoOrientations = <DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  static const _fullscreenOrientations = <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  WebViewController? _webViewController;
  StreamSubscription<Map<String, dynamic>>? _webPlayerEventsSub;
  Timer? _directEmbedSync;
  Timer? _embedStartupTimer;
  final _directEmbedSlotKey = GlobalKey();
  String? _webIframeViewType;
  bool _directWebVideo = false;
  DateTime _openedAt = DateTime.now();
  bool _completed = false;
  bool _embedReady = false;
  bool _embedStartupFailed = false;
  bool _isFullscreen = false;
  Duration _embedDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _attachVideoListener();
    if (!kIsWeb) {
      unawaited(_allowVideoRotation());
    }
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
    widget.controller?.removeListener(_onVideoChanged);
    _directEmbedSync?.cancel();
    _embedStartupTimer?.cancel();
    _webPlayerEventsSub?.cancel();
    final viewType = _webIframeViewType;
    if (_directWebVideo && viewType != null) {
      disposeDirectWebVideo(viewType);
    }
    if (!kIsWeb) {
      unawaited(_restoreAppOrientations());
    }
    super.dispose();
  }

  Future<void> _allowVideoRotation() async {
    await SystemChrome.setPreferredOrientations(_videoOrientations);
  }

  Future<void> _restoreAppOrientations() async {
    await SystemChrome.setPreferredOrientations(_appOrientations);
  }

  /// Whether the fullscreen-rotation button can be shown for the current mode.
  bool get _canGoFullscreen {
    if (kIsWeb || _isFullscreen) return false;
    if (widget.isEmbed) {
      return _webViewController != null && _embedReady;
    }
    final controller = widget.controller;
    return controller != null && controller.value.isInitialized;
  }

  /// Opens the video in a fullscreen landscape route reusing the same
  /// controller, then restores the on-page orientations when it closes.
  Future<void> _enterFullscreen() async {
    if (!_canGoFullscreen) return;

    // Hide the inline platform view before the fullscreen route builds so a
    // single WebView surface exists at any time.
    setState(() => _isFullscreen = true);

    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    unawaited(SystemChrome.setPreferredOrientations(_fullscreenOrientations));

    try {
      await Navigator.of(context, rootNavigator: true).push(
        PageRouteBuilder<void>(
          fullscreenDialog: true,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, _, _) => _FullscreenVideoPage(
            videoController: widget.isEmbed ? null : widget.controller,
            webViewController: widget.isEmbed ? _webViewController : null,
          ),
        ),
      );
    } finally {
      unawaited(enableAppEdgeToEdge());
      if (mounted) {
        setState(() => _isFullscreen = false);
        // Back on the module page: keep the existing "rotation allowed"
        // behavior instead of forcing landscape.
        unawaited(_allowVideoRotation());
      } else {
        unawaited(_restoreAppOrientations());
      }
    }
  }

  void _attachVideoListener() {
    widget.controller?.addListener(_onVideoChanged);
  }

  void _listenForWebEmbedEvents(String viewType) {
    _webPlayerEventsSub?.cancel();
    if (!kIsWeb) return;
    _webPlayerEventsSub = secureEmbedPlayerEvents(
      viewType,
    ).listen(_processEmbedPlayerPayload);
  }

  void _onVideoChanged() {
    if (!mounted) return;
    final controller = widget.controller;
    if (controller == null || !controller.value.isInitialized) return;
    final position = controller.value.position;
    final duration = controller.value.duration;
    if (_hasReachedVideoEnd(position, duration)) {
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
    _embedDuration = Duration.zero;
    _embedStartupTimer?.cancel();
    _embedStartupFailed = false;
    _embedReady = false;
    if (kIsWeb) {
      final playerUrl = BunnyPlayerEmbedHtml.ensurePlayerJsUrl(embedUrl);
      final previousView = _webIframeViewType;
      if (_directWebVideo && previousView != null) {
        disposeDirectWebVideo(previousView);
      }
      _directWebVideo = usesDirectWebVideoEmbed;
      _webIframeViewType = _directWebVideo
          ? mountDirectWebVideo(url: playerUrl, title: widget.title)
          : registerSecureIframe(
              url: playerUrl,
              title: widget.title,
              // Bunny's signed player already isolates its cross-origin content.
              // An additional iframe sandbox prevents reliable HLS playback on
              // iOS WebKit, including Chrome and Safari on iPhone.
              sandbox: false,
            );
      _listenForWebEmbedEvents(_webIframeViewType!);
      _embedReady = true;
      if (_directWebVideo) {
        _directEmbedSync ??= Timer.periodic(
          const Duration(milliseconds: 250),
          (_) => _placeDirectEmbed(),
        );
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _placeDirectEmbed(),
        );
      }
      return;
    }
    final params = WebViewPlatform.instance is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams(allowsInlineMediaPlayback: true)
        : const PlatformWebViewControllerCreationParams();
    final controller = WebViewController.fromPlatformCreationParams(params);
    _webViewController = controller;
    _embedStartupTimer = Timer(
      const Duration(seconds: 20),
      () => _reportEmbedStartupFailure(controller, 'ready_timeout'),
    );
    unawaited(_loadNativeEmbed(controller, embedUrl));
  }

  Future<void> _loadNativeEmbed(
    WebViewController controller,
    String embedUrl,
  ) async {
    try {
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setBackgroundColor(Colors.black);
      await controller.addJavaScriptChannel(
        'OmunduPlayer',
        onMessageReceived: (message) {
          if (_webViewController == controller) _handlePlayerMessage(message);
        },
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: _allowEmbedNavigation,
          onWebResourceError: (error) {
            if (error.isForMainFrame == true) {
              _reportEmbedStartupFailure(
                controller,
                'navigation_${error.errorCode}',
              );
            }
          },
          onPageFinished: (_) async {
            if (!mounted || _webViewController != controller) return;
            try {
              await controller.runJavaScript(BunnyPlayerEmbedHtml.injectScript);
            } catch (_) {
              _reportEmbedStartupFailure(controller, 'bridge_setup');
            }
          },
        ),
      );
      if (!mounted || _webViewController != controller) return;
      await controller.loadRequest(
        Uri.parse(BunnyPlayerEmbedHtml.ensurePlayerJsUrl(embedUrl)),
      );
    } catch (_) {
      _reportEmbedStartupFailure(controller, 'webview_load');
    }
  }

  void _reportEmbedStartupFailure(WebViewController controller, String reason) {
    if (!mounted ||
        _webViewController != controller ||
        _embedReady ||
        _embedStartupFailed) {
      return;
    }
    _embedStartupTimer?.cancel();
    AppLogger.w('Bunny player startup failed: $reason');
    setState(() => _embedStartupFailed = true);
  }

  NavigationDecision _allowEmbedNavigation(NavigationRequest request) {
    final allowed = isAllowedEmbedNavigation(
      embedUrl: widget.embedUrl,
      requestUrl: request.url,
    );
    return allowed ? NavigationDecision.navigate : NavigationDecision.prevent;
  }

  void _handlePlayerMessage(JavaScriptMessage message) {
    try {
      final payload = jsonDecode(message.message) as Map<String, dynamic>;
      _processEmbedPlayerPayload(payload);
    } catch (_) {
      // Ignore malformed messages from the embedded player.
    }
  }

  void _processEmbedPlayerPayload(Map<String, dynamic> payload) {
    if (!mounted) return;
    final event = payload['event'] as String? ?? '';
    if (EnvConfig.enableLogging && event != 'timeupdate') {
      AppLogger.d('Bunny embed event: $payload');
    }
    if (event == 'duration') {
      final reportedDuration = (payload['duration'] as num?)?.round() ?? 0;
      if (reportedDuration > 0) {
        _embedDuration = Duration(seconds: reportedDuration);
      }
      return;
    }
    if (!kIsWeb && event == 'error') {
      final controller = _webViewController;
      if (controller != null) {
        _reportEmbedStartupFailure(controller, 'media_error');
      }
      return;
    }
    if (event == 'ready' || event == 'play') {
      _embedStartupTimer?.cancel();
      if (!_embedReady || _embedStartupFailed) {
        setState(() {
          _embedReady = true;
          _embedStartupFailed = false;
        });
      }
      return;
    }
    if (event == 'pause') {
      return;
    }
    if (event == 'fullscreenchange') {
      if (!kIsWeb && payload['active'] == true) {
        unawaited(_allowVideoRotation());
      }
      return;
    }
    if (event == 'timeupdate') {
      final seconds = (payload['seconds'] as num?)?.round() ?? 0;
      final reportedDuration = (payload['duration'] as num?)?.round() ?? 0;
      if (reportedDuration > 0) {
        _embedDuration = Duration(seconds: reportedDuration);
      } else if (seconds > _embedDuration.inSeconds) {
        _embedDuration = Duration(seconds: seconds);
      }
      if (seconds > 0) {
        widget.onProgress?.call(
          positionSeconds: seconds,
          durationSeconds: reportedDuration > 0 ? reportedDuration : null,
          timeSpentSeconds: _elapsedSeconds(),
        );
      }
      if (shouldCompleteEmbedVideo(
        event: event,
        seconds: seconds,
        duration: _embedDuration.inSeconds,
      )) {
        unawaited(
          _complete(
            positionSeconds: seconds,
            durationSeconds: _embedDuration.inSeconds,
          ),
        );
      }
      return;
    }
    if (event == 'ended') {
      final seconds = (payload['seconds'] as num?)?.round() ?? 0;
      final reportedDuration = (payload['duration'] as num?)?.round() ?? 0;
      final trackedDuration = math.max(
        reportedDuration,
        _embedDuration.inSeconds,
      );
      final trackedSeconds = math.max(seconds, trackedDuration);
      if (!shouldCompleteEmbedVideo(
        event: event,
        seconds: trackedSeconds,
        duration: trackedDuration,
      )) {
        return;
      }
      unawaited(
        _complete(
          positionSeconds: trackedSeconds,
          durationSeconds: trackedDuration,
        ),
      );
    }
  }

  Future<void> _complete({int? positionSeconds, int? durationSeconds}) async {
    if (_completed) return;
    _completed = true;
    final resolvedDuration = TrainingCompletion.resolveMediaDurationSeconds(
      durationSeconds: durationSeconds,
      positionSeconds: positionSeconds,
    );
    final resolvedPosition = positionSeconds ?? resolvedDuration;
    if (resolvedDuration == null ||
        resolvedPosition == null ||
        resolvedPosition <= 0) {
      _completed = false;
      return;
    }
    final succeeded = await widget.onCompleted(
      positionSeconds: resolvedPosition,
      durationSeconds: resolvedDuration,
      timeSpentSeconds: TrainingCompletion.effectiveTimeSpentSeconds(
        durationSeconds: resolvedDuration,
        elapsedSeconds: _elapsedSeconds(minimum: 10),
      ),
    );
    if (!succeeded) {
      _completed = false;
    }
  }

  bool _hasReachedVideoEnd(Duration position, Duration duration) {
    if (duration.inMilliseconds <= 0) return false;
    return position.inMilliseconds >= duration.inMilliseconds;
  }

  int _elapsedSeconds({int minimum = 1}) {
    final elapsed = DateTime.now().difference(_openedAt).inSeconds;
    return elapsed < minimum ? minimum : elapsed;
  }

  void _placeDirectEmbed() {
    if (!mounted || !_directWebVideo) return;
    final viewType = _webIframeViewType;
    final context = _directEmbedSlotKey.currentContext;
    final box = context?.findRenderObject() as RenderBox?;
    if (viewType == null || box == null || !box.attached || !box.hasSize) {
      if (viewType != null) {
        placeDirectWebVideo(
          viewType,
          left: 0,
          top: 0,
          width: 0,
          height: 0,
          visible: false,
        );
      }
      return;
    }
    final topLeft = box.localToGlobal(Offset.zero);
    final size = box.size;
    final view = View.of(this.context);
    final screen = view.physicalSize / view.devicePixelRatio;
    final visible =
        size.width >= 8 &&
        size.height >= 8 &&
        topLeft.dy < screen.height &&
        topLeft.dy + size.height > 0 &&
        topLeft.dx < screen.width &&
        topLeft.dx + size.width > 0;
    placeDirectWebVideo(
      viewType,
      left: topLeft.dx,
      top: topLeft.dy,
      width: size.width,
      height: size.height,
      visible: visible,
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = widget.isEmbed ? _buildEmbedPlayer() : _buildDirectPlayer();
    return SizedBox(
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.zero,
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            body,
            if (_canGoFullscreen)
              Positioned(
                top: 6,
                right: 6,
                child: _FullscreenButton(
                  tooltip: tr('training.module_video_fullscreen'),
                  onPressed: () => unawaited(_enterFullscreen()),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Shown in place of the inline player while the fullscreen route is open.
  Widget _buildFullscreenPlaceholder() => const AspectRatio(
    aspectRatio: 16 / 9,
    child: ColoredBox(
      color: Colors.black,
      child: Center(
        child: Icon(
          Icons.screen_rotation_rounded,
          color: Colors.white38,
          size: 40,
        ),
      ),
    ),
  );

  Widget _buildDirectPlayer() {
    final controller = widget.controller;
    if (controller == null || !controller.value.isInitialized) {
      return _PlayerMessage(message: tr('training.module_video_init_error'));
    }
    if (_isFullscreen) {
      return _buildFullscreenPlaceholder();
    }

    final aspectRatio = controller.value.aspectRatio == 0
        ? 16 / 9
        : controller.value.aspectRatio;

    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ColoredBox(
        color: Colors.black,
        child: Center(child: VideoPlayer(controller)),
      ),
    );
  }

  Widget _buildEmbedPlayer() {
    if (kIsWeb) {
      final viewType = _webIframeViewType;
      if (viewType == null || viewType.isEmpty) {
        return _PlayerMessage(message: tr('training.module_video_init_error'));
      }
      if (_directWebVideo) {
        return AspectRatio(
          key: _directEmbedSlotKey,
          aspectRatio: 16 / 9,
          child: const ColoredBox(color: Colors.black),
        );
      }
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: Colors.black,
          child: buildSecureIframeView(viewType),
        ),
      );
    }
    final controller = _webViewController;
    if (controller == null) {
      return _PlayerMessage(message: tr('training.module_video_init_error'));
    }
    if (_isFullscreen) {
      return _buildFullscreenPlaceholder();
    }
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 16 / 9,
          child: ColoredBox(
            color: Colors.black,
            child: WebViewWidget(
              key: ObjectKey(controller),
              controller: controller,
            ),
          ),
        ),
        if (!_embedReady && !_embedStartupFailed)
          const LinearProgressIndicator(),
        if (_embedStartupFailed)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(tr('training.module_video_init_error')),
                TextButton(
                  onPressed: () => setState(_initWebView),
                  child: Text(tr('common.retry')),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Small circular overlay button that opens the fullscreen landscape player.
class _FullscreenButton extends StatelessWidget {
  const _FullscreenButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.black.withValues(alpha: 0.38),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            Icons.screen_rotation_rounded,
            color: Colors.white.withValues(alpha: 0.95),
            size: 16,
          ),
        ),
      ),
    ),
  );
}

/// Fullscreen landscape page reusing the already-initialized controllers.
///
/// Exactly one of [videoController] / [webViewController] is provided. The
/// inline player hides its own platform view while this page is open, so the
/// shared WebView surface is only attached here.
class _FullscreenVideoPage extends StatelessWidget {
  const _FullscreenVideoPage({this.videoController, this.webViewController});

  final VideoPlayerController? videoController;
  final WebViewController? webViewController;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Stack(
      fit: StackFit.expand,
      children: [
        _buildPlayer(),
        Positioned(
          top: 8,
          left: 8,
          child: SafeArea(
            child: _FullscreenExitButton(
              tooltip: tr('training.module_video_exit_fullscreen'),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _buildPlayer() {
    final webController = webViewController;
    if (webController != null) {
      return SizedBox.expand(
        child: ColoredBox(
          color: Colors.black,
          child: WebViewWidget(controller: webController),
        ),
      );
    }

    final controller = videoController;
    if (controller == null || !controller.value.isInitialized) {
      return _PlayerMessage(message: tr('training.module_video_init_error'));
    }
    final aspectRatio = controller.value.aspectRatio == 0
        ? 16 / 9
        : controller.value.aspectRatio;
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: VideoPlayer(controller),
    );
  }
}

class _FullscreenExitButton extends StatelessWidget {
  const _FullscreenExitButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: Colors.black.withValues(alpha: 0.38),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(
            Icons.fullscreen_exit_rounded,
            color: Colors.white.withValues(alpha: 0.95),
            size: 18,
          ),
        ),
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
