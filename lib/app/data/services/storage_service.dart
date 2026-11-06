// lib/app/data/services/storage_service.dart
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Upload an XFile in a way that works on Android, iOS and Web.
  /// putFile() depends on dart:io and therefore cannot be used by Flutter Web.
  static Future<void> _putXFile(Reference ref, XFile file) async {
    final bytes = await file.readAsBytes();
    final contentType = file.mimeType ?? _contentTypeForName(file.name);
    await ref.putData(
      bytes,
      SettableMetadata(contentType: contentType),
    );
  }

  static String _contentTypeForName(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) return 'image/heic';
    return 'image/jpeg';
  }

  static Future<String?> uploadUserProfile(String userId, XFile file) async {
    try {
      final ref = _storage.ref('users/profile/$userId.jpg');
      await _putXFile(ref, file);
      return await ref.getDownloadURL();
    } catch (e) {
      print('Upload User Profile Error: $e');
      return null;
    }
  }

  static Future<String> uploadShopLogo(XFile file, String shopId) async {
    final ref = _storage.ref('shops/logos/$shopId.jpg');
    await _putXFile(ref, file);
    return await ref.getDownloadURL();
  }

  static Future<String> uploadShopGallery(XFile file, String shopId) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref = _storage.ref('shops/gallery/${shopId}_$timestamp.jpg');
    await _putXFile(ref, file);
    return await ref.getDownloadURL();
  }

  static Future<String> uploadShopInsight(XFile file, String shopId) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref = _storage.ref('shops/insights/${shopId}_$timestamp.jpg');
    await _putXFile(ref, file);
    return await ref.getDownloadURL();
  }

  static Future<String> uploadProductMainImage(
    XFile file,
    String productId,
  ) async {
    final ref = _storage.ref('products/main/$productId.jpg');
    await _putXFile(ref, file);
    return await ref.getDownloadURL();
  }

  static Future<String> uploadProductGalleryImage(
    XFile file,
    String productId,
  ) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final ref = _storage.ref('products/gallery/${productId}_$timestamp.jpg');
    await _putXFile(ref, file);
    return await ref.getDownloadURL();
  }

  static Future<void> deleteImage(String imageUrl) async {
    try {
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      print('Delete Image Error: $e');
    }
  }

  static Future<String> uploadShopBanner(XFile file, String shopId) async {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final ref = _storage.ref('shops/banners/${shopId}_$timestamp.jpg');
      await _putXFile(ref, file);
      return await ref.getDownloadURL();
    } catch (e) {
      print('Upload Shop Banner Error: $e');
      rethrow;
    }
  }

  static Future<void> deleteShopBanner(String bannerUrl) async {
    try {
      if (bannerUrl.contains('firebasestorage.googleapis.com')) {
        final ref = _storage.refFromURL(bannerUrl);
        await ref.delete();
        print('Firebase banner deleted: $bannerUrl');
      } else {
        print('External banner URL skipped (cannot delete): $bannerUrl');
      }
    } catch (e) {
      print('Delete Shop Banner Error (non-critical): $e');
    }
  }
}
