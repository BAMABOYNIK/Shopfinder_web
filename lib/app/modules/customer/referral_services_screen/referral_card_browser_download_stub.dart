import 'dart:typed_data';

/// Native builds do not have browser downloads. This project targets web.
/// Kept as a conditional-import stub so `flutter test` and `flutter analyze`
/// also work on the Dart VM without importing browser-only APIs.
void downloadReferralCardInBrowser(Uint8List jpegBytes, {required String filename}) {
  throw UnsupportedError('The referral browser download is available on web only.');
}
