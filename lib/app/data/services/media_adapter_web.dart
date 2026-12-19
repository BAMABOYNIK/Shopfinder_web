import 'dart:typed_data';
import 'dart:js_interop';

@JS('monomartResize')
external JSPromise<JSUint8Array?> _resize(
  JSUint8Array bytes,
  JSNumber size,
  JSNumber quality,
);
@JS('monomartEncodeVideo')
external JSPromise<JSUint8Array?> _encode(JSUint8Array bytes);
Future<Uint8List?> encodeVideo(Uint8List bytes) async {
  try {
    return (await _encode(
      bytes.toJS,
    ).toDart.timeout(const Duration(seconds: 55)))?.toDart;
  } catch (_) {
    return null;
  }
}

Future<Uint8List> resizeImage(Uint8List bytes, String path) async {
  final profile = path.startsWith('users/profile/');
  final logo = path.startsWith('shops/logos/');
  final edge =
      profile || logo
          ? 640
          : path.startsWith('shops/insights/')
          ? 1920
          : 1600;
  try {
    final encoded =
        await _resize(
          bytes.toJS,
          edge.toJS,
          (profile
                  ? 0.75
                  : logo
                  ? 0.84
                  : 0.82)
              .toJS,
        ).toDart;
    return encoded?.toDart ?? bytes;
  } catch (_) {
    return bytes;
  }
}
