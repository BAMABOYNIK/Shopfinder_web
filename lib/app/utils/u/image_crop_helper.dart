
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

class ImageCropHelper {
  static Future<XFile?> cropProductImage(XFile image) async {
    final cropped = await ImageCropper().cropImage(
      sourcePath: image.path,
      compressFormat: ImageCompressFormat.jpg,
      maxWidth: 1600,
      maxHeight: 1600,
      compressQuality: 82,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Product Image',
          lockAspectRatio: false,
          hideBottomControls: false,
          aspectRatioPresets: [
            ProductPortraitAspectRatio(),
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio3x2,
          ],
        ),
        IOSUiSettings(
          title: 'Crop Product Image',
          aspectRatioPresets: [
            ProductPortraitAspectRatio(),
            CropAspectRatioPreset.square,
            CropAspectRatioPreset.ratio3x2,
          ],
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
      ],
    );

    if (cropped == null) return null;
    return XFile(cropped.path);
  }
}


/// Recommended product-photo crop.
///
/// Product cropping intentionally exposes only 3:4, 1:1 and 3:2.
class ProductPortraitAspectRatio implements CropAspectRatioPresetData {
  @override
  (int, int)? get data => (3, 4);

  @override
  String get name => '3:4 (Recommended)';
}
