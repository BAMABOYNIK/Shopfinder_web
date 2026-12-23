import 'web_upload_check.dart';
import 'package:shopfinder/app/utils/document_id.dart';
import 'public_media.dart';
import 'media_adapter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'local_product_video_controller.dart';

class ProductVideoQuota {
  final int used;
  final int limit;
  const ProductVideoQuota(this.used, this.limit);
  int get remaining => (limit - used).clamp(0, limit).toInt();
}

/// Video metadata and quotas must be written through Cloud Functions, not by
/// editing Firestore from the phone. The backend verifies MP4/MOV duration.
class ProductVideoService {
  static const maxDuration = Duration(seconds: 20);
  static const maxBytes = 25 * 1024 * 1024;

  static final _functions = FirebaseFunctions.instance;
  static final _db = FirebaseFirestore.instance;

  static Future<ProductVideoQuota> getQuota(String shopId) async {
    if (!validDocumentId(shopId)) return const ProductVideoQuota(0, 0);
    final shop = await _db.collection('shops').doc(shopId).get();
    final data = shop.data() ?? <String, dynamic>{};
    var limit = (data['videoLimit'] as num?)?.toInt() ?? 0;
    final packageId = data['activePackageId'];
    if (limit == 0 && packageId is String && validDocumentId(packageId)) {
      final package =
          await _db
              .collection('packages')
              .doc(packageId)
              .get();
      limit = (package.data()?['videoLimit'] as num?)?.toInt() ?? 0;
    }
    return ProductVideoQuota((data['videoUsed'] as num?)?.toInt() ?? 0, limit);
  }

  /// Validate after recording or picking. Camera's maxDuration is not a
  /// security boundary and Gallery selection does not enforce it.
  static Future<Duration> validateLocal(XFile file) async {
    final bytes = await file.length();
    if (bytes > maxBytes) {
      throw Exception('Video must be 25 MB or smaller.');
    }
    // On Flutter Web file.path may be a blob: URL with no extension.
    final extension = file.name.split('.').last.toLowerCase();
    if (!{'mp4', 'mov', 'm4v'}.contains(extension)) {
      throw Exception('Please select an MP4 or MOV video.');
    }
    final player = createLocalProductVideoController(file.path);
    try {
      await player.initialize();
      final duration = player.value.duration;
      if (duration <= Duration.zero) {
        throw Exception('Could not read video duration. Choose an MP4 video.');
      }
      if (duration > maxDuration) {
        final seconds = (duration.inMilliseconds / 1000).toStringAsFixed(1);
        throw Exception('This video is $seconds seconds long. Maximum allowed is 20 seconds. Please select or record a shorter video.');
      }
      return duration;
    } finally {
      await player.dispose();
    }
  }

  static Future<String> save({
    required String shopId,
    required String productId,
    required XFile file,
  }) async {
    await validateLocal(file);
    final original = await file.readAsBytes();
    final smaller =
        original.length > 4 * 1024 * 1024 ? await encodeVideo(original) : null;
    final bytes = smaller ?? original;
    if (PublicMedia.enabled) await WebUploadCheck.beforeUpload();
    final begin = await _functions.httpsCallable('beginProductVideo').call({
      'useR2': PublicMedia.enabled,
      'shopId': shopId,
      'productId': productId,
    });
    final token = (begin.data as Map)['token'].toString();
    final storagePath = 'products/videos/$shopId/$productId/$token.mp4';
    final ext =
        smaller != null ? 'mp4' : file.name.split('.').last.toLowerCase();
    final contentType =
        ext == 'mov'
            ? 'video/quicktime'
            : ext == 'm4v'
            ? 'video/x-m4v'
            : 'video/mp4';
    try {
      final grant = (begin.data as Map)['grant'];
      if (grant is Map) {
        await PublicMedia.send(grant, bytes, contentType);
      } else {
        await FirebaseStorage.instance
            .ref(storagePath)
            .putData(
              bytes,
              SettableMetadata(
                contentType: contentType,
                cacheControl: 'private, max-age=2592000, immutable',
              ),
            );
      }
      final completed = await _functions
          .httpsCallable('completeProductVideo')
          .call({'shopId': shopId, 'productId': productId, 'token': token});
      return (completed.data as Map)['videoUrl'] as String;
    } catch (_) {
      // The old video survives a failed replacement; release the pending slot.
      try {
        await _functions.httpsCallable('cancelProductVideo').call({
          'shopId': shopId,
          'productId': productId,
          'token': token,
        });
      } catch (_) {
        /* Hourly server cleanup recovers abandoned reservations. */
      }
      rethrow;
    }
  }

  static Future<void> remove({
    required String shopId,
    required String productId,
  }) async {
    await _functions.httpsCallable('removeProductVideo').call({
      'shopId': shopId,
      'productId': productId,
    });
  }
}
