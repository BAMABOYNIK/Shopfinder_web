import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Convert the screen-captured referral card into an actual JPEG image.
/// High quality and 4:4:4 chroma sampling preserve the QR's sharp edges.
Uint8List encodeReferralCardJpeg(Uint8List pngBytes) {
  final capturedCard = img.decodePng(pngBytes);
  if (capturedCard == null) {
    throw StateError('Could not decode the referral card preview');
  }
  return img.encodeJpg(
    capturedCard,
    quality: 100,
    chroma: img.JpegChroma.yuv444,
  );
}
