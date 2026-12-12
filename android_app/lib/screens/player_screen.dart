import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../main.dart';
import '../services/api_client.dart';
import '../models/media_item.dart';

const _pipChannel = MethodChannel('nova_cinema/pip');

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.item, this.resumeSeconds});
  final MediaItem item;
  final int? resumeSeconds;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  Timer? _saveTimer;
  bool _loading = true;
  bool _controlsVisible = true;
  bool _pipMode = false;
  bool _isLandscape = false;
  String? _error;
  int _lastSave = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _pipChannel.setMethodCallHandler((call) async {
      if (call.method == 'pipChanged' && mounted) {
        setState(() => _pipMode = call.arguments == true);
      }
    });
    _start();
  }

  Future<void> _start() async {
    final previous = _controller;
    _controller = null;
    previous?.removeListener(_onVideoUpdate);
    await previous?.dispose();
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    VideoPlayerController? controller;
    try {
      final isMySeed = widget.item.id.startsWith('http') ||
          widget.item.raw['source'] == 'myseed';
      final data = isMySeed
          ? await apiClient.mySeedResolve(widget.item.id)
          : await apiClient.stream(
              widget.item.realId.isEmpty ? widget.item.id : widget.item.realId);
      final rawUrl = (data['url'] ?? '').toString();
      final proxied = (data['proxied'] ?? '').toString();
      final url = proxied.isNotEmpty
          ? apiClient.resolveMediaUrl(proxied)
          : apiClient.resolveMediaUrl(rawUrl);
      if (url.isEmpty || !url.startsWith('http')) {
        throw const ApiException('لم يرجع مصدر تشغيل صالحاً من الـAPI');
      }
      final headers = <String, String>{};
      final userAgent =
          (data['userAgent'] ?? data['user_agent'] ?? '').toString();
      if (userAgent.isNotEmpty) headers['User-Agent'] = userAgent;
      controller = VideoPlayerController.networkUrl(
        Uri.parse(url),
        httpHeaders: headers,
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
      );
      await controller.initialize().timeout(const Duration(seconds: 45));
      if (!mounted) {
        await controller.dispose();
        return;
      }
      final saved = widget.resumeSeconds ??
          localStore.progressFor(widget.item.id)?.seconds ??
          0;
      final maxResume = controller.value.duration.inSeconds - 15;
      if (saved > 5 && maxResume > 0 && saved < maxResume) {
        await controller.seekTo(Duration(seconds: saved));
      }
      controller.addListener(_onVideoUpdate);
      _controller = controller;
      await _pipChannel.invokeMethod<void>('setPipEnabled', {'enabled': true});
      setState(() => _loading = false);
      await controller.play();
      _saveTimer?.cancel();
      _saveTimer =
          Timer.periodic(const Duration(seconds: 4), (_) => _saveProgress());
    } catch (error) {
      if (controller != null) await controller.dispose();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  void _onVideoUpdate() {
    if (!mounted || _controller == null) return;
    final value = _controller!.value;
    if (value.hasError && _error == null) {
      setState(() {
        _loading = false;
        _error = value.errorDescription ??
            tr('تعذر تشغيل الفيديو', 'Playback failed');
      });
    } else if (value.isInitialized && _loading) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveProgress() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastSave < 3000) return;
    _lastSave = now;
    await localStore.saveProgress(
      widget.item,
      controller.value.position,
      controller.value.duration,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _saveProgress();
    }
  }

  Future<void> _seekBy(int seconds) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final duration = controller.value.duration;
    final current = controller.value.position;
    final nextSeconds =
        (current.inSeconds + seconds).clamp(0, duration.inSeconds);
    await controller.seekTo(Duration(seconds: nextSeconds));
    await _saveProgress();
  }

  Future<void> _togglePip() async {
    if (!Platform.isAndroid) {
      _message(tr('ميزة PiP متاحة على Android فقط.',
          'PiP is available on Android only.'));
      return;
    }
    try {
      final success = await _pipChannel.invokeMethod<bool>('enterPip') ?? false;
      if (!success && mounted) {
        _message(tr('PiP يحتاج Android 8 أو أحدث.',
            'PiP requires Android 8 or newer.'));
      }
    } on PlatformException catch (error) {
      _message(error.message ?? tr('تعذر تفعيل PiP.', 'Could not start PiP.'));
    }
  }

  Future<void> _toggleFullscreen() async {
    _isLandscape = !_isLandscape;
    await SystemChrome.setPreferredOrientations(_isLandscape
        ? const [
            DeviceOrientation.landscapeLeft,
            DeviceOrientation.landscapeRight
          ]
        : const [DeviceOrientation.portraitUp]);
    if (mounted) setState(() {});
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  String _time(Duration value) {
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0
        ? '$hours:$minutes:$seconds'
        : '${value.inMinutes}:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready = controller != null && controller.value.isInitialized;
    final value = ready ? controller.value : null;
    final duration = value?.duration ?? Duration.zero;
    final position = value?.position ?? Duration.zero;
    final max = duration.inSeconds > 0 ? duration.inSeconds.toDouble() : 1.0;
    final current = position.inSeconds.clamp(0, max.toInt()).toDouble();

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) _saveProgress();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (!_pipMode) setState(() => _controlsVisible = !_controlsVisible);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (ready)
                Center(
                  child: AspectRatio(
                    aspectRatio: controller.value.aspectRatio > 0
                        ? controller.value.aspectRatio
                        : 16 / 9,
                    child: VideoPlayer(controller),
                  ),
                )
              else
                const Center(
                    child: Icon(Icons.movie_filter_outlined,
                        size: 66, color: Colors.white24)),
              if (_loading)
                Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  CircularProgressIndicator(color: appPreferences.accentColor),
                  const SizedBox(height: 14),
                  Text(tr('جارٍ تجهيز المشغل…', 'Preparing player…'),
                      style: const TextStyle(color: Colors.white70)),
                ])),
              if (_error != null)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 48, color: Colors.orangeAccent),
                        const SizedBox(height: 12),
                        Text(
                            tr('تعذر تشغيل هذا المصدر',
                                'This source could not be played'),
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text(_error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                            onPressed: _start,
                            icon: const Icon(Icons.refresh),
                            label: Text(tr('إعادة المحاولة', 'Retry'))),
                      ],
                    ),
                  ),
                ),
              if (!_pipMode && _controlsVisible && _error == null)
                _PlayerControls(
                  item: widget.item,
                  controller: controller,
                  current: current,
                  max: max,
                  durationLabel: _time(duration),
                  positionLabel: _time(position),
                  onBack: () async {
                    await _saveProgress();
                    if (context.mounted) Navigator.pop(context);
                  },
                  onSeek: (value) =>
                      controller?.seekTo(Duration(seconds: value.round())),
                  onSeekBack: () => _seekBy(-10),
                  onSeekForward: () => _seekBy(10),
                  onPip: _togglePip,
                  onFullscreen: _toggleFullscreen,
                  fullscreen: _isLandscape,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    _saveProgress();
    _pipChannel.invokeMethod<void>(
        'setPipEnabled', {'enabled': false}).catchError((_) {});
    SystemChrome.setPreferredOrientations(const []);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controller?.removeListener(_onVideoUpdate);
    _controller?.dispose();
    _pipChannel.setMethodCallHandler(null);
    super.dispose();
  }
}

class _PlayerControls extends StatelessWidget {
  const _PlayerControls({
    required this.item,
    required this.controller,
    required this.current,
    required this.max,
    required this.durationLabel,
    required this.positionLabel,
    required this.onBack,
    required this.onSeek,
    required this.onSeekBack,
    required this.onSeekForward,
    required this.onPip,
    required this.onFullscreen,
    required this.fullscreen,
  });

  final MediaItem item;
  final VideoPlayerController? controller;
  final double current;
  final double max;
  final String durationLabel;
  final String positionLabel;
  final VoidCallback onBack;
  final ValueChanged<double> onSeek;
  final VoidCallback onSeekBack;
  final VoidCallback onSeekForward;
  final VoidCallback onPip;
  final VoidCallback onFullscreen;
  final bool fullscreen;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Colors.black.withValues(alpha: .28),
        child: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                      onPressed: onBack, icon: const Icon(Icons.arrow_back)),
                  Expanded(
                      child: Text(item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800))),
                  IconButton(
                      tooltip: 'Picture in Picture',
                      onPressed: onPip,
                      icon: const Icon(Icons.picture_in_picture_alt)),
                  IconButton(
                      tooltip: tr('ملء الشاشة', 'Fullscreen'),
                      onPressed: onFullscreen,
                      icon: Icon(fullscreen
                          ? Icons.fullscreen_exit
                          : Icons.fullscreen)),
                ],
              ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                    onPressed: onSeekBack,
                    iconSize: 38,
                    tooltip: '-10 seconds',
                    icon: const Icon(Icons.replay_10_rounded)),
                const SizedBox(width: 18),
                IconButton(
                  onPressed: () {
                    final player = controller;
                    if (player == null) return;
                    player.value.isPlaying ? player.pause() : player.play();
                  },
                  iconSize: 54,
                  icon: Icon(controller?.value.isPlaying == true
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_fill_rounded),
                ),
                const SizedBox(width: 18),
                IconButton(
                    onPressed: onSeekForward,
                    iconSize: 38,
                    tooltip: '+10 seconds',
                    icon: const Icon(Icons.forward_10_rounded)),
              ],
            ),
            const Spacer(),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Row(
                  children: [
                    Text(positionLabel, style: const TextStyle(fontSize: 11)),
                    Expanded(
                      child: Slider(
                        value: current.clamp(0, max),
                        min: 0,
                        max: max,
                        onChanged: onSeek,
                        activeColor: appPreferences.accentColor,
                        inactiveColor: Colors.white30,
                      ),
                    ),
                    Text(durationLabel, style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
