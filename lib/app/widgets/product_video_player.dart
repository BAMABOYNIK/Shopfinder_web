import '../data/services/local_product_video_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

/// One player instance for the small popup and its full-screen mode: switching
/// layouts does not restart the video. Closing the dialog disposes the player.
Future<void> showProductVideoPreview(BuildContext context, String url) async {
  if (url.trim().isEmpty) return;
  await showDialog<void>(
    context: context,
    useSafeArea: false,
    barrierColor: Colors.black87,
    builder: (_) => _ProductVideoDialog(url: url),
  );
}

Future<void> showLocalProductVideoPreview(BuildContext context, String path) async {
  await showDialog<void>(
    context: context,
    useSafeArea: false,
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
  late final VideoPlayerController _player;
  late final Future<void> _ready;
  bool _fullscreen = false;
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    _player = widget.localPath != null
        ? createLocalProductVideoController(widget.localPath!)
        : VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _ready = _initialize();
  }

  Future<void> _initialize() async {
    await _player.initialize();
    await _player.setLooping(false);
    await _player.play();
  }

  void _setFullscreen() {
    setState(() => _fullscreen = !_fullscreen);
    SystemChrome.setEnabledSystemUIMode(
      _fullscreen ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _player.dispose();
    super.dispose();
  }

  String _time(Duration duration) {
    final seconds = duration.inSeconds;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: _fullscreen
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
            if (snapshot.hasError) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.error_outline, color: Colors.white),
                  const SizedBox(height: 8),
                  const Text('Unable to play this video',
                      style: TextStyle(color: Colors.white)),
                  TextButton(onPressed: () => Navigator.pop(context),
                      child: const Text('Close')),
                ]),
              );
            }
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            return Stack(children: [
              Center(
                child: AspectRatio(
                  aspectRatio: _player.value.aspectRatio > 0
                      ? _player.value.aspectRatio : 9 / 16,
                  child: VideoPlayer(_player),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: IconButton(
                  tooltip: 'Close video',
                  style: IconButton.styleFrom(backgroundColor: Colors.black45),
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
                    final elapsed = value.position.inMilliseconds.clamp(0, total);
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(children: [
                        IconButton(
                          tooltip: value.isPlaying ? 'Pause' : 'Play / replay',
                          color: Colors.white,
                          icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                          onPressed: () async {
                            if (value.isPlaying) {
                              await _player.pause();
                            } else {
                              if (total > 0 && elapsed >= total) {
                                await _player.seekTo(Duration.zero);
                              }
                              await _player.play();
                            }
                          },
                        ),
                        Text(_time(value.position),
                            style: const TextStyle(color: Colors.white, fontSize: 10)),
                        Expanded(
                          child: Slider(
                            value: total > 0 ? elapsed.toDouble() : 0.0,
                            max: total > 0 ? total.toDouble() : 1.0,
                            onChanged: total > 0 ? (v) => _player.seekTo(
                              Duration(milliseconds: v.toInt())) : null,
                          ),
                        ),
                        IconButton(
                          tooltip: _muted ? 'Unmute' : 'Mute',
                          color: Colors.white,
                          icon: Icon(_muted ? Icons.volume_off : Icons.volume_up, size: 20),
                          onPressed: () {
                            setState(() => _muted = !_muted);
                            _player.setVolume(_muted ? 0 : 1);
                          },
                        ),
                        IconButton(
                          tooltip: _fullscreen ? 'Exit full screen' : 'Full screen',
                          color: Colors.white,
                          icon: Icon(_fullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
                          onPressed: _setFullscreen,
                        ),
                      ]),
                    );
                  },
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
