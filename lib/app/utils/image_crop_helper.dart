import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

class ImageCropHelper {
  static const MethodChannel _productCropChannel = MethodChannel(
    'com.codenest.shopfinder/product_crop',
  );

  static Future<XFile?> cropProductImage(XFile image) async {
    // Android uses a tiny native uCrop wrapper so the crop rectangle remains
    // resizable by gesture while always preserving the selected ratio.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final croppedPath = await _productCropChannel.invokeMethod<String>(
        'cropProductImage',
        {'sourcePath': image.path},
      );

      if (croppedPath == null || croppedPath.isEmpty) return null;
      return XFile(croppedPath);
    }

    final cropped = await ImageCropper().cropImage(
      sourcePath: image.path,
      compressFormat: ImageCompressFormat.jpg,
      maxWidth: 1600,
      maxHeight: 1600,
      compressQuality: 82,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Product Image',
          lockAspectRatio: true,
          hideBottomControls: false,
          initAspectRatio: ProductPortraitAspectRatio(),
          aspectRatioPresets: [
            ProductPortraitAspectRatio(),
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio3x2,
          ],
        ),
        IOSUiSettings(
          title: 'Crop Product Image',
          // The frame stays resizable, but its current selected ratio is kept.
          aspectRatioLockEnabled: true,
          aspectRatioPresets: [
            ProductPortraitAspectRatio(),
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio3x2,
          ],
        ),
        if (Get.context != null)
          WebUiSettings(
            context: Get.context!,
          ),
      ],
    );

    if (cropped == null) return null;
    return XFile(cropped.path);
  }

  static Future<XFile?> cropBannerImage(XFile image) async {
    final cropped = await ImageCropper().cropImage(
      sourcePath: image.path,
      aspectRatio: const CropAspectRatio(ratioX: 16, ratioY: 9),
      compressFormat: ImageCompressFormat.jpg,
      maxWidth: 1600,
      maxHeight: 1600,
      compressQuality: 82,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Banner',
          lockAspectRatio: true,
          initAspectRatio: CropAspectRatioPreset.ratio16x9,
        ),
        IOSUiSettings(
          title: 'Crop Banner',
          aspectRatioLockEnabled: true,
        ),
        if (Get.context != null)
          WebUiSettings(
            context: Get.context!,
          ),
      ],
    );

    if (cropped == null) return null;
    return XFile(cropped.path);
  }
}

/// Recommended product-photo crop (3:4).
///
/// Only the word "Recommended" is shown in the cropper UI.
class ProductPortraitAspectRatio implements CropAspectRatioPresetData {
  @override
  (int, int)? get data => (3, 4);

  @override
  String get name => 'Recommended';
}
