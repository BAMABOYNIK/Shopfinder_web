import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:web/web.dart' as web;

@JS('monomartFinalizeRecording')
external JSPromise<JSUint8Array> _finalizeRecording(JSUint8Array bytes);

Future<XFile?> recordProductVideo(BuildContext context) => showDialog<XFile>(
  context: context,
  barrierDismissible: false,
  builder: (_) => const _TimedVideoRecorder(),
);

class _TimedVideoRecorder extends StatefulWidget {
  const _TimedVideoRecorder();

  @override
  State<_TimedVideoRecorder> createState() => _TimedVideoRecorderState();
}

class _TimedVideoRecorderState extends State<_TimedVideoRecorder> {
  final web.HTMLVideoElement video =
      web.HTMLVideoElement()
        ..autoplay = true
        ..muted = true;
  web.MediaStream? stream;
  web.MediaRecorder? recorder;
  Timer? timer;
  int remaining = 20;
  bool recording = false;
  bool busy = true;
  bool completed = false;
  bool useBackCamera = true;
  bool switchingCamera = false;
  String? error;
  final List<web.Blob> chunks = [];

  @override
  void initState() {
    super.initState();

    video.style.width = '100%';
    video.style.height = '100%';
    video.style.setProperty('object-fit', 'contain');
    video.setAttribute('playsinline', 'true');
    video.style.setProperty('pointer-events', 'none');
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    if (mounted)
      setState(() {
        busy = true;
        error = null;
      });
    try {
      if (!web.MediaRecorder.isTypeSupported('video/mp4')) {
        throw StateError(
          'Use Upload video to choose an MP4 file. This browser cannot record MP4.',
        );
      }
      final mediaDevices = web.window.navigator.mediaDevices;
      // Request the phone's rear camera on first opening. Desktop browsers
      // without facing-mode support fall back to their default camera.
      web.MediaStream media;
      try {
        media =
            await mediaDevices
                .getUserMedia(
                  web.MediaStreamConstraints(
                    video: web.MediaTrackConstraints(
                      facingMode: (useBackCamera ? 'environment' : 'user').toJS,
                    ),
                    audio: true.toJS,
                  ),
                )
                .toDart;
      } catch (_) {
        media =
            await mediaDevices
                .getUserMedia(
                  web.MediaStreamConstraints(
                    video: true.toJS,
                    audio: true.toJS,
                  ),
                )
                .toDart;
      }
      if (!mounted) {
        for (final track in media.getTracks().toDart) {
          track.stop();
        }
        return;
      }
      stream = media;
      video.srcObject = media;

      final newRecorder = web.MediaRecorder(
        media,
        web.MediaRecorderOptions(mimeType: 'video/mp4'),
      );
      newRecorder.ondataavailable =
          ((web.Event event) {
            final blob = (event as web.BlobEvent).data;
            if (blob.size > 0) chunks.add(blob);
          }).toJS;
      recorder = newRecorder;
      if (mounted) setState(() => busy = false);
    } catch (e) {
      _releaseCamera();
      if (mounted)
        setState(() {
          busy = false;
          error = e.toString();
        });
    }
  }

  Future<void> _flipCamera() async {
    if (recording || busy || switchingCamera) return;
    setState(() {
      switchingCamera = true;
    });
    _releaseCamera();
    recorder = null;
    useBackCamera = !useBackCamera;
    try {
      await _initialize();
    } finally {
      if (mounted) setState(() => switchingCamera = false);
    }
  }

  void _start() {
    final active = recorder;
    if (active == null || recording || busy || switchingCamera) return;
    remaining = 20;
    chunks.clear();
    try {
      active.start();
      setState(() => recording = true);
      final elapsed = Stopwatch()..start();
      timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
        if (!mounted || !recording) {
          t.cancel();
          return;
        }
        if (elapsed.elapsedMilliseconds >= 19700) {
          t.cancel();
          setState(() => remaining = 0);
          unawaited(_stop());
        } else if (remaining != 20 - elapsed.elapsed.inSeconds) {
          setState(() => remaining = 20 - elapsed.elapsed.inSeconds);
        }
      });
    } catch (e) {
      _releaseCamera();
      setState(() => error = 'Could not start recording: $e');
    }
  }

  Future<void> _stop() async {
    final active = recorder;
    if (!recording || active == null) return;
    timer?.cancel();
    setState(() {
      recording = false;
      busy = true;
    });
    final stopped = Completer<void>();
    active.onstop =
        ((web.Event event) {
          if (!stopped.isCompleted) stopped.complete();
        }).toJS;
    try {
      active.stop();
      await stopped.future.timeout(const Duration(seconds: 8));
      if (chunks.isEmpty) throw StateError('No video was captured.');
      if (!mounted) return;
      if (chunks.fold<int>(0, (sum, b) => sum + b.size) > 25 * 1024 * 1024)
        throw StateError('Recording exceeds 25 MB. Try a shorter clip.');
      final bytes = BytesBuilder(copy: false);
      for (final chunk in chunks) {
        final buffer = await chunk.arrayBuffer().toDart;
        bytes.add(buffer.toDart.asUint8List());
      }
      _releaseCamera();
      if (!mounted) return;
      final Uint8List result;
      try {
        result =
            (await _finalizeRecording(
              bytes.takeBytes().toJS,
            ).toDart.timeout(const Duration(seconds: 20))).toDart;
      } catch (_) {
        throw StateError(
          'This browser could not finalize MP4. Close the camera and choose Upload video.',
        );
      }
      if (result.isEmpty) throw StateError('Recording was empty.');
      completed = true;
      if (mounted) {
        Navigator.pop(
          context,
          XFile.fromData(
            result,
            name: 'shopfinder_recording.mp4',
            mimeType: 'video/mp4',
          ),
        );
      }
    } catch (e) {
      _releaseCamera();
      if (mounted)
        setState(() {
          busy = false;
          error = 'Recording failed: $e';
        });
    }
  }

  void _releaseCamera() {
    timer?.cancel();
    for (final track
        in stream?.getTracks().toDart ?? <web.MediaStreamTrack>[]) {
      track.stop();
    }
    stream = null;
    video.srcObject = null;
  }

  @override
  void dispose() {
    final active = recorder;
    if (active != null && active.state == 'recording') {
      try {
        active.stop();
      } catch (_) {}
    }
    _releaseCamera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(
      child: Stack(
        fit: StackFit.expand,
        children: [
          HtmlElementView.fromTagName(
            tagName: 'div',
            onElementCreated: (element) {
              final host = element as web.HTMLDivElement;
              host.style.width = '100%';
              host.style.height = '100%';
              host.style.setProperty('pointer-events', 'none');
              host.appendChild(video);
            },
          ),
          // Controls remain accessible over the full-screen preview.
          Positioned(
            top: 8,
            left: 12,
            right: 12,
            child: Row(
              children: [
                IconButton.filledTonal(
                  tooltip: 'Close camera',
                  onPressed:
                      busy && recording ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
                const Spacer(),
                IconButton.filledTonal(
                  tooltip: 'Switch front/back camera',
                  onPressed:
                      recording || busy || switchingCamera ? null : _flipCamera,
                  icon: const Icon(Icons.cameraswitch_outlined),
                ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '00:${remaining.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    color: remaining <= 5 ? Colors.red : Colors.white,
                  ),
                ),
                const Text(
                  'Maximum 20 seconds',
                  style: TextStyle(color: Colors.white),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.amber),
                    ),
                  ),
                const SizedBox(height: 12),
                if (!recording && !busy && error == null && !completed)
                  FilledButton.icon(
                    onPressed: _start,
                    icon: const Icon(Icons.fiber_manual_record),
                    label: const Text('Start recording'),
                  ),
                if (recording)
                  FilledButton.icon(
                    onPressed: _stop,
                    icon: const Icon(Icons.stop),
                    label: const Text('Stop & use video'),
                  ),
                if (busy) const CircularProgressIndicator(),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
