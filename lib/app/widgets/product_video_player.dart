import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../data/services/local_product_video_controller.dart';

/// All customer and shopkeeper video previews use the same player.
/// Initialize once per dialog, never autoplay (browsers can block it),
/// and dispose the controller when the dialog closes.
Future<void> showProductVideoPreview(BuildContext context, String url) async {
  final trimmed = url.trim();
  final uri = Uri.tryParse(trimmed);
  if (uri == null ||
      !uri.hasAuthority ||
      (uri.scheme != 'https' && uri.scheme != 'http')) {
    debugPrint('Product video: invalid remote URL');
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('This product video is unavailable.')),
      );
    }
    return;
  }
  await showDialog<void>(
    context: context,
    useSafeArea: false,
    barrierColor: Colors.black87,
    builder: (_) => _ProductVideoDialog(url: trimmed),
  );
}

Future<void> showLocalProductVideoPreview(
  BuildContext context,
  String path,
) async {
  if (path.trim().isEmpty) return;
  await showDialog<void>(
    context: context,
    useSafeArea: false,
    barrierColor: Colors.black87,
    builder: (_) => _ProductVideoDialog(url: '', localPath: path),
  );
}

class _ProductVideoDialog extends StatefulWidget {
  final String url;
  final String? localPath;
  const _ProductVideoDialog({required this.url, this.localPath});

  @override
  State<_ProductVideoDialog> createState() => _ProductVideoDialogState();
}

class _ProductVideoDialogState extends State<_ProductVideoDialog> {
  late VideoPlayerController _player;
  late Future<void> _ready;
  bool _fullscreen = false;
  bool _muted = false;
  bool _loadFailed = false;
  String? _playbackError;

  @override
  void initState() {
    super.initState();
    _openPlayer();
  }

  VideoPlayerController _makePlayer() =>
      widget.localPath != null
          ? createLocalProductVideoController(widget.localPath!)
          : VideoPlayerController.networkUrl(Uri.parse(widget.url));

  void _openPlayer() {
    _loadFailed = false;
    _playbackError = null;
    _player = _makePlayer();
    _player.addListener(_onPlayerChanged);
    _ready = _initialize(_player);
  }

  Future<void> _initialize(VideoPlayerController player) async {
    try {
      await player.initialize();
      if (!mounted || !identical(player, _player)) return;
      await player.setLooping(false);
      // Explicit user gesture is needed to start playback in many browsers.
      // Do not call play() here; the Play button below starts playback.
    } catch (error) {
      debugPrint('Product video initialization failed');
      if (mounted && identical(player, _player)) {
        setState(() => _loadFailed = true);
      }
      rethrow;
    }
  }

  void _onPlayerChanged() {
    if (!mounted) return;
    final error = _player.value.errorDescription;
    if (error != null && error != _playbackError) {
      debugPrint('Product video playback error');
      setState(() => _playbackError = error);
    }
  }

  Future<void> _retry() async {
    final old = _player;
    old.removeListener(_onPlayerChanged);
    setState(_openPlayer);
    // Dispose of the previous player after replacing it. Retrying does not
    // reload any other dashboard data or affect the image cache.
    await old.dispose();
  }

  Future<void> _togglePlayback() async {
    try {
      final value = _player.value;
      if (value.isPlaying) {
        await _player.pause();
      } else {
        if (value.duration > Duration.zero &&
            value.position >= value.duration) {
          await _player.seekTo(Duration.zero);
        }
        await _player.play();
      }
    } catch (error) {
      debugPrint('Product video play/pause failed');
      if (mounted) {
        setState(() => _playbackError = 'Playback failed. Please retry.');
      }
    }
  }

  void _setFullscreen() {
    setState(() => _fullscreen = !_fullscreen);
    if (!kIsWeb) {
      SystemChrome.setEnabledSystemUIMode(
        _fullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    }
  }

  @override
  void dispose() {
    _player.removeListener(_onPlayerChanged);
    if (!kIsWeb) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _player.dispose();
    super.dispose();
  }

  String _time(Duration duration) {
    final seconds = duration.inSeconds;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  Widget _errorPanel() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, color: Colors.white70, size: 36),
          const SizedBox(height: 10),
          const Text(
            'Unable to play this video',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 5),
          const Text(
            'Check your connection or video format and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                onPressed: _retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding:
          _fullscreen
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 18, vertical: 32),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_fullscreen ? 0 : 15),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: _fullscreen ? screen.width : screen.width * .92,
        height: _fullscreen ? screen.height : screen.height * .56,
        child: FutureBuilder<void>(
          future: _ready,
          builder: (context, snapshot) {
            if (_loadFailed || snapshot.hasError || _playbackError != null) {
              return _errorPanel();
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            return Stack(
              children: [
                Center(
                  child: AspectRatio(
                    aspectRatio:
                        _player.value.aspectRatio > 0
                            ? _player.value.aspectRatio
                            : 9 / 16,
                    child: VideoPlayer(_player),
                  ),
                ),
                // A visible Play button avoids autoplay policy failures and
                // allows playback to start after a real tap/click.
                AnimatedBuilder(
                  animation: _player,
                  builder:
                      (context, _) =>
                          _player.value.isPlaying
                              ? const SizedBox.shrink()
                              : Center(
                                child: IconButton.filled(
                                  tooltip: 'Play video',
                                  onPressed: _togglePlayback,
                                  icon: const Icon(Icons.play_arrow, size: 38),
                                ),
                              ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: IconButton(
                    tooltip: 'Close video',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black45,
                    ),
                    color: Colors.white,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                Positioned(
                  left: 6,
                  right: 6,
                  bottom: 6,
                  child: AnimatedBuilder(
                    animation: _player,
                    builder: (context, _) {
                      final value = _player.value;
                      final total = value.duration.inMilliseconds;
                      final elapsed = value.position.inMilliseconds.clamp(
                        0,
                        total,
                      );
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip:
                                  value.isPlaying ? 'Pause' : 'Play / replay',
                              color: Colors.white,
                              icon: Icon(
                                value.isPlaying
                                    ? Icons.pause
                                    : Icons.play_arrow,
                              ),
                              onPressed: _togglePlayback,
                            ),
                            Text(
                              _time(value.position),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            ),
                            Expanded(
                              child: Slider(
                                value: total > 0 ? elapsed.toDouble() : 0.0,
                                max: total > 0 ? total.toDouble() : 1.0,
                                onChanged:
                                    total > 0
                                        ? (v) => _player.seekTo(
                                          Duration(milliseconds: v.toInt()),
                                        )
                                        : null,
                              ),
                            ),
                            IconButton(
                              tooltip: _muted ? 'Unmute' : 'Mute',
                              color: Colors.white,
                              icon: Icon(
                                _muted ? Icons.volume_off : Icons.volume_up,
                                size: 20,
                              ),
                              onPressed: () async {
                                final mute = !_muted;
                                try {
                                  await _player.setVolume(mute ? 0 : 1);
                                  if (mounted) setState(() => _muted = mute);
                                } catch (error) {
                                  debugPrint('Product video volume failed');
                                }
                              },
                            ),
                            IconButton(
                              tooltip:
                                  _fullscreen
                                      ? 'Exit full screen'
                                      : 'Full screen',
                              color: Colors.white,
                              icon: Icon(
                                _fullscreen
                                    ? Icons.fullscreen_exit
                                    : Icons.fullscreen,
                              ),
                              onPressed: _setFullscreen,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
