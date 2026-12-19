import 'media_adapter.dart';
import 'public_media.dart';
import 'shop_global.dart';
// lib/app/data/services/storage_service.dart
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  // Concurrent gallery selections can land in the same millisecond.
  static int _lastId = 0;
  static int _nextId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    return _lastId = now > _lastId ? now : _lastId + 1;
  }

  static Future<String> _upload(
    Reference ref,
    XFile file, {
    bool versioned = false,
  }) async {
    final bytes = await resizeImage(await file.readAsBytes(), ref.fullPath);
    if (bytes.isEmpty) throw const FormatException('Empty image');
    final type =
        bytes.length >= 4 &&
                bytes[0] == 0x89 &&
                bytes[1] == 0x50 &&
                bytes[2] == 0x4e &&
                bytes[3] == 0x47
            ? 'image/png'
            : bytes.length >= 2 && bytes[0] == 0xff && bytes[1] == 0xd8
            ? 'image/jpeg'
            : file.mimeType ?? 'image/jpeg';
    if (PublicMedia.enabled && ref.fullPath.startsWith('products/')) {
      final url = await PublicMedia.image(
        ShopGlobal.instance.shopId,
        bytes,
        type,
      );
      if (url != null) return url;
    }
    await ref.putData(
      bytes,
      SettableMetadata(
        contentType: type,
        cacheControl:
            versioned
                ? 'private, max-age=2592000, immutable'
                : 'private, max-age=300, must-revalidate',
      ),
    );
    final url = await ref.getDownloadURL();
    return versioned ? url : '$url&v=${_nextId()}';
  }

  // Snapshot the selection before waiting. Preserve the display order.
  static Future<List<String>> uploadBatch(
    Iterable<XFile> selection,
    Future<String> Function(XFile) upload,
  ) async {
    final files = selection.toList(growable: false);
    final urls = <String>[];
    for (var i = 0; i < files.length; i += 2) {
      urls.addAll(await Future.wait(files.skip(i).take(2).map(upload)));
    }
    return urls;
  }

  // Upload User Profile Photo
  static Future<String?> uploadUserProfile(String userId, XFile file) async {
    try {
      final ref = _storage.ref('users/profile/$userId.jpg');
      return await _upload(ref, file);
    } catch (e) {
      print("Upload User Profile Error: $e");
      return null;
    }
  }

  // Upload Shop Logo
  static Future<String> uploadShopLogo(XFile file, String shopId) async {
    final ref = _storage.ref('shops/logos/$shopId.jpg');
    return await _upload(ref, file);
  }

  // Upload Shop Gallery (Multiple Images)
  static Future<String> uploadShopGallery(XFile file, String shopId) async {
    final timestamp = _nextId();
    final ref = _storage.ref('shops/gallery/${shopId}_$timestamp.jpg');
    return await _upload(ref, file, versioned: true);
  }

  // Upload Shop Insight photo (resized on selection)
  static Future<String> uploadShopInsight(XFile file, String shopId) async {
    final timestamp = _nextId();
    final ref = _storage.ref('shops/insights/${shopId}_$timestamp.jpg');
    return await _upload(ref, file, versioned: true);
  }

  // Upload Product Main Image
  static Future<String> uploadProductMainImage(
    XFile file,
    String productId,
  ) async {
    final ref = _storage.ref('products/main/$productId.jpg');
    return await _upload(ref, file);
  }

  // Upload Product Gallery Image
  static Future<String> uploadProductGalleryImage(
    XFile file,
    String productId,
  ) async {
    final timestamp = _nextId();
    final ref = _storage.ref('products/gallery/${productId}_$timestamp.jpg');
    return await _upload(ref, file, versioned: true);
  }

  // Delete image (optional helper)
  static Future<void> deleteImage(String imageUrl) async {
    try {
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      print("Delete Image Error: $e");
    }
  }

  /// Uploads a banner image for a specific shop
  /// Path: shops/banners/{shopId}_{timestamp}.jpg
  static Future<String> uploadShopBanner(XFile file, String shopId) async {
    try {
      final timestamp = _nextId();
      final ref = _storage.ref('shops/banners/${shopId}_$timestamp.jpg');
      return await _upload(ref, file, versioned: true);
    } catch (e) {
      print("Upload Shop Banner Error: $e");
      rethrow;
    }
  }

  // SHOP BANNERS - DELETE (Safe for both Firebase & External URLs)
  // ========================
  static Future<void> deleteShopBanner(String bannerUrl) async {
    try {
      // Check if it's a Firebase Storage URL before attempting deletion
      if (bannerUrl.contains('firebasestorage.googleapis.com') ||
          bannerUrl.contains('firebasestorage.googleapis.com')) {
        // It's a Firebase Storage URL - safe to delete
        final ref = _storage.refFromURL(bannerUrl);
        await ref.delete();
        print('Firebase banner deleted');
      } else {
        // External URL (e.g., imgur, cloudinary, direct link) - skip deletion
        print('External banner retained');
      }
    } catch (e) {
      print("Delete Shop Banner Error (non-critical): $e");
      // Don't rethrow - external URLs will always "fail" deletion gracefully
    }
  }
}
