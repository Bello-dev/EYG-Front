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
  bool _completed = false;
  bool _controlsVisible = true;
  bool _isMuted = false;
  bool _embedReady = false;
  bool _embedPlaying = false;
  bool _embedMuted = false;
  double _embedVolume = 100;
  Duration _embedPosition = Duration.zero;
  Duration _embedDuration = Duration.zero;
  double _playbackSpeed = 1;
  double _volume = 1;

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
        position >= duration - const Duration(milliseconds: 700)) {
      unawaited(
        _complete(
          positionSeconds: duration.inSeconds,
          durationSeconds: duration.inSeconds,
        ),
      );
    }
    setState(() {});
  }

  void _initWebView() {
    final embedUrl = widget.embedUrl;
    if (embedUrl == null || embedUrl.isEmpty) return;
    _openedAt = DateTime.now();
    _completed = false;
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
        setState(() => _embedPlaying = true);
        return;
      }
      if (event == 'pause') {
        setState(() => _embedPlaying = false);
        return;
      }
      if (event == 'volume') {
        final volume = (payload['volume'] as num?)?.toDouble();
        if (volume != null) {
          setState(() {
            _embedVolume = volume.clamp(0, 100).toDouble();
            _embedMuted = _embedVolume == 0;
          });
        }
        return;
      }
      if (event == 'timeupdate') {
        final seconds = (payload['seconds'] as num?)?.toDouble() ?? 0;
        final duration = (payload['duration'] as num?)?.toDouble() ?? 0;
        setState(() {
          _embedPosition = Duration(milliseconds: (seconds * 1000).round());
          _embedDuration = Duration(milliseconds: (duration * 1000).round());
        });
        return;
      }
      if (event == 'ended') {
        setState(() => _embedPlaying = false);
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
    await widget.onCompleted(
      positionSeconds: positionSeconds,
      durationSeconds: durationSeconds,
      timeSpentSeconds: _elapsedSeconds(minimum: 10),
    );
  }

  int _elapsedSeconds({int minimum = 1}) {
    final elapsed = DateTime.now().difference(_openedAt).inSeconds;
    return elapsed < minimum ? minimum : elapsed;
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

    final duration = controller.value.duration;
    final position = controller.value.position;
    final max = duration.inMilliseconds <= 0
        ? 1.0
        : duration.inMilliseconds.toDouble();
    final current = position.inMilliseconds.clamp(0, max.toInt()).toDouble();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => setState(() => _controlsVisible = !_controlsVisible),
          child: AspectRatio(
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
                if (_controlsVisible) _buildDirectOverlay(controller),
              ],
            ),
          ),
        ),
        _buildTimeline(
          value: current,
          max: max,
          position: position,
          duration: duration,
          onChanged: (value) =>
              controller.seekTo(Duration(milliseconds: value.round())),
        ),
        _buildDirectToolbar(controller),
      ],
    );
  }

  Widget _buildDirectOverlay(VideoPlayerController controller) => DecoratedBox(
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.24)),
    child: Center(
      child: Wrap(
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _RoundVideoButton(
            icon: Icons.replay_10_rounded,
            onPressed: () => _seekRelative(controller, -10),
          ),
          _RoundVideoButton(
            icon: controller.value.isPlaying
                ? Icons.pause_rounded
                : Icons.play_arrow_rounded,
            size: 68,
            iconSize: 38,
            onPressed: () {
              controller.value.isPlaying
                  ? controller.pause()
                  : controller.play();
              setState(() {});
            },
          ),
          _RoundVideoButton(
            icon: Icons.forward_10_rounded,
            onPressed: () => _seekRelative(controller, 10),
          ),
        ],
      ),
    ),
  );

  Widget _buildDirectToolbar(VideoPlayerController controller) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton.filledTonal(
          tooltip: controller.value.isPlaying
              ? tr('training.module_pause')
              : tr('training.module_play'),
          onPressed: () {
            controller.value.isPlaying ? controller.pause() : controller.play();
            setState(() {});
          },
          icon: Icon(
            controller.value.isPlaying
                ? Icons.pause_rounded
                : Icons.play_arrow_rounded,
          ),
        ),
        IconButton(
          tooltip: tr('training.video_mute'),
          onPressed: () async {
            _isMuted = !_isMuted;
            await controller.setVolume(_isMuted ? 0 : _volume);
            if (mounted) setState(() {});
          },
          icon: Icon(
            _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          ),
        ),
        SizedBox(
          width: 118,
          child: Slider(
            value: _isMuted ? 0 : _volume,
            onChanged: (value) async {
              _volume = value;
              _isMuted = value == 0;
              await controller.setVolume(value);
              if (mounted) setState(() {});
            },
          ),
        ),
        PopupMenuButton<double>(
          tooltip: tr('training.video_speed'),
          initialValue: _playbackSpeed,
          onSelected: (value) async {
            _playbackSpeed = value;
            await controller.setPlaybackSpeed(value);
            if (mounted) setState(() {});
          },
          itemBuilder: (context) => const [0.75, 1.0, 1.25, 1.5, 2.0]
              .map(
                (speed) => PopupMenuItem<double>(
                  value: speed,
                  child: Text('${speed}x'),
                ),
              )
              .toList(),
          child: _ToolbarPill(
            icon: Icons.speed_rounded,
            label: '${_playbackSpeed}x',
          ),
        ),
        IconButton(
          tooltip: tr('training.video_fullscreen'),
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

  Widget _buildEmbedPlayer() {
    if (kIsWeb) {
      final viewType = _webIframeViewType;
      if (viewType == null || viewType.isEmpty) {
        return _PlayerMessage(message: tr('training.module_video_init_error'));
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: widget.isFullscreen
                ? MediaQuery.of(context).size.aspectRatio
                : 16 / 9,
            child: ColoredBox(
              color: Colors.black,
              child: buildSecureIframeView(viewType),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Row(
              children: [
                const Icon(Icons.lock_outline_rounded, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    tr('training.module_secure_video_ready'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: () => _complete(
                    positionSeconds: widget.estimatedDurationSeconds,
                    durationSeconds: widget.estimatedDurationSeconds,
                  ),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text(tr('training.video_mark_complete')),
                ),
              ],
            ),
          ),
        ],
      );
    }
    final controller = _webViewController;
    if (controller == null) {
      return _PlayerMessage(message: tr('training.module_video_init_error'));
    }
    final duration = _embedDuration.inMilliseconds > 0
        ? _embedDuration
        : Duration(seconds: widget.estimatedDurationSeconds);
    final max = duration.inMilliseconds.toDouble();
    final current = _embedPosition.inMilliseconds
        .clamp(0, max.toInt())
        .toDouble();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AspectRatio(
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
            ],
          ),
        ),
        _buildTimeline(
          value: current,
          max: max <= 0 ? 1 : max,
          position: _embedPosition,
          duration: duration,
          onChanged: _embedReady
              ? (value) => _runPlayerJs(
                  'window.mhSetCurrentTime(${(value / 1000).round()});',
                )
              : null,
        ),
        _buildEmbedToolbar(),
      ],
    );
  }

  Widget _buildEmbedToolbar() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        IconButton.filledTonal(
          tooltip: _embedPlaying
              ? tr('training.module_pause')
              : tr('training.module_play'),
          onPressed: _embedReady
              ? () => _runPlayerJs(
                  _embedPlaying ? 'window.mhPause();' : 'window.mhPlay();',
                )
              : null,
          icon: Icon(
            _embedPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          ),
        ),
        IconButton(
          tooltip: tr('training.video_rewind_10'),
          onPressed: _embedReady
              ? () => _runPlayerJs('window.mhSeekBy(-10);')
              : null,
          icon: const Icon(Icons.replay_10_rounded),
        ),
        IconButton(
          tooltip: tr('training.video_forward_10'),
          onPressed: _embedReady
              ? () => _runPlayerJs('window.mhSeekBy(10);')
              : null,
          icon: const Icon(Icons.forward_10_rounded),
        ),
        IconButton(
          tooltip: tr('training.video_mute'),
          onPressed: _embedReady
              ? () {
                  _embedMuted
                      ? _runPlayerJs('window.mhUnmute();')
                      : _runPlayerJs('window.mhMute();');
                  setState(() => _embedMuted = !_embedMuted);
                }
              : null,
          icon: Icon(
            _embedMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          ),
        ),
        SizedBox(
          width: 118,
          child: Slider(
            value: _embedMuted ? 0 : _embedVolume,
            max: 100,
            onChanged: _embedReady
                ? (value) {
                    setState(() {
                      _embedVolume = value;
                      _embedMuted = value == 0;
                    });
                    _runPlayerJs('window.mhSetVolume(${value.round()});');
                  }
                : null,
          ),
        ),
        IconButton(
          tooltip: tr('training.video_fullscreen'),
          onPressed: widget.isFullscreen ? _closeFullscreen : _openFullscreen,
          icon: Icon(
            widget.isFullscreen
                ? Icons.fullscreen_exit_rounded
                : Icons.fullscreen_rounded,
          ),
        ),
        FilledButton.icon(
          onPressed: _embedReady
              ? () => _complete(
                  positionSeconds: _embedPosition.inSeconds > 0
                      ? _embedPosition.inSeconds
                      : widget.estimatedDurationSeconds,
                  durationSeconds: _embedDuration.inSeconds > 0
                      ? _embedDuration.inSeconds
                      : widget.estimatedDurationSeconds,
                )
              : null,
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: Text(tr('training.video_mark_complete')),
        ),
      ],
    ),
  );

  Widget _buildTimeline({
    required double value,
    required double max,
    required Duration position,
    required Duration duration,
    required ValueChanged<double>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
    child: Row(
      children: [
        Text(
          _formatDuration(position),
          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        ),
        Expanded(
          child: Slider(
            value: value.clamp(0, max).toDouble(),
            max: max,
            onChanged: onChanged,
          ),
        ),
        Text(
          _formatDuration(duration),
          style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        ),
      ],
    ),
  );

  Future<void> _runPlayerJs(String script) async {
    try {
      await _webViewController?.runJavaScript(script);
    } catch (_) {
      // The iframe may still be initializing; control taps can be ignored.
    }
  }

  Future<void> _seekRelative(
    VideoPlayerController controller,
    int seconds,
  ) async {
    final target = controller.value.position + Duration(seconds: seconds);
    final duration = controller.value.duration;
    final clamped = target < Duration.zero
        ? Duration.zero
        : target > duration
        ? duration
        : target;
    await controller.seekTo(clamped);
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
      function post(event, data) {
        MentorHerPlayer.postMessage(JSON.stringify(Object.assign({event: event}, data || {})));
      }
      player.on('ready', function() {
        post('ready');
        player.getDuration(function(duration) { post('timeupdate', {seconds: lastTime, duration: duration || 0}); });
      });
      player.on('play', function() { post('play'); });
      player.on('pause', function() { post('pause'); });
      player.on('timeupdate', function(data) {
        lastTime = data && data.seconds ? data.seconds : 0;
        post('timeupdate', {seconds: lastTime, duration: data && data.duration ? data.duration : 0});
      });
      player.on('ended', function() { post('ended'); });
      player.on('error', function(error) { post('error', {message: String(error || '')}); });
      window.mhPlay = function() { player.play(); };
      window.mhPause = function() { player.pause(); };
      window.mhMute = function() { player.mute(); post('volume', {volume: 0}); };
      window.mhUnmute = function() { player.unmute(); player.getVolume(function(v) { post('volume', {volume: v || 100}); }); };
      window.mhSetVolume = function(value) { player.setVolume(value); post('volume', {volume: value}); };
      window.mhSetCurrentTime = function(seconds) { player.setCurrentTime(Math.max(0, seconds)); };
      window.mhSeekBy = function(delta) { player.getCurrentTime(function(seconds) { player.setCurrentTime(Math.max(0, (seconds || lastTime || 0) + delta)); }); };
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

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = ((totalSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }
}

class _RoundVideoButton extends StatelessWidget {
  const _RoundVideoButton({
    required this.icon,
    required this.onPressed,
    this.size = 54,
    this.iconSize = 28,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: IconButton.filled(
      onPressed: onPressed,
      icon: Icon(icon, size: iconSize),
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.9),
        foregroundColor: AppColors.primaryDeep,
      ),
    ),
  );
}

class _ToolbarPill extends StatelessWidget {
  const _ToolbarPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: AppColors.surfaceTint,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.primary.withValues(alpha: 0.08)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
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
