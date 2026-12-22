import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

Future<XFile?> recordProductVideo(BuildContext context) =>
    ImagePicker().pickVideo(
      source: ImageSource.camera,
      maxDuration: const Duration(seconds: 20),
    );
