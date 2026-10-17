import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Web-only: ask the browser to download the real JPEG bytes. There is no
/// mobile gallery on Flutter Web, so do not use gallery-saving plugins here.
void downloadReferralCardInBrowser(Uint8List jpegBytes, {required String filename}) {
  if (jpegBytes.isEmpty) {
    throw StateError('Cannot download an empty referral image');
  }
  // Data URLs work for both the JS and Wasm Flutter web renderers, without
  // requiring dart:html (which is unavailable with Wasm).
  final url = Uri.dataFromBytes(jpegBytes, mimeType: 'image/jpeg').toString();
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = filename;
  final body = web.document.body;
  if (body == null) {
    throw StateError('Browser document is not ready for download');
  }
  body.appendChild(anchor);
  try {
    anchor.click();
  } finally {
    anchor.remove();
  }
}
