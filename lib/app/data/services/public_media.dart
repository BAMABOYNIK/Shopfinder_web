import 'web_upload_check.dart';
import 'dart:typed_data';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:http/http.dart' as http;

class PublicMedia {
  static const enabled = bool.fromEnvironment('USE_R2');
  static Future<void> send(Map grant, Uint8List bytes, String type) async {
    final url = Uri.parse(grant['uploadUrl'] as String);
    if (url.scheme != 'https')
      throw const FormatException('Invalid upload URL');
    final response = await http
        .put(url, body: bytes, headers: {'Content-Type': type})
        .timeout(const Duration(minutes: 5));
    if (response.statusCode != 201)
      throw Exception('Media upload failed (${response.statusCode})');
  }

  static Future<String?> image(
    String shop,
    Uint8List bytes,
    String type,
  ) async {
    if (shop.isEmpty || bytes.length > 5 * 1048576) return null;
    await WebUploadCheck.beforeUpload();
    final response = await FirebaseFunctions.instance
        .httpsCallable('authorizePublicImage')
        .call({'shopId': shop});
    final grant = response.data as Map;
    await send(grant, bytes, type);
    return grant['publicUrl'] as String;
  }
}
