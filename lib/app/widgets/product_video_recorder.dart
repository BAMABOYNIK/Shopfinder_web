import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'product_video_recorder_stub.dart'
    if (dart.library.js_interop) 'product_video_recorder_web.dart'
    as platform;

/// In-browser recording with a visible countdown where supported.
/// On other targets the camera picker is used and duration is validated later.
Future<XFile?> recordProductVideo(BuildContext context) =>
    platform.recordProductVideo(context);
