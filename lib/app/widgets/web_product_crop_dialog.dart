import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// Browser-friendly crop confirmation. Unlike a system cropper modal this keeps
/// ratio choice, crop positioning, and the Done action in the Flutter UI.
Future<XFile?> showWebProductCropDialog(
  BuildContext context,
  XFile file,
) async {
  final source = await file.readAsBytes();
  final decoded = img.decodeImage(source);
  if (decoded == null) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This image format cannot be cropped. Choose a JPG or PNG image.',
          ),
        ),
      );
    }
    return null;
  }
  if (!context.mounted) return null;
  return showDialog<XFile>(
    context: context,
    barrierDismissible: false,
    builder:
        (_) => _ProductCropDialog(
          file: file,
          source: img.bakeOrientation(decoded),
        ),
  );
}

class _CropOption {
  final String title;
  final double? ratio;
  const _CropOption(this.title, this.ratio);
}

class _ProductCropDialog extends StatefulWidget {
  final XFile file;
  final img.Image source;
  const _ProductCropDialog({required this.file, required this.source});

  @override
  State<_ProductCropDialog> createState() => _ProductCropDialogState();
}

class _ProductCropDialogState extends State<_ProductCropDialog> {
  static const options = [
    _CropOption('3:4 Recommended', 3 / 4),
    _CropOption('1:1 Square', 1),
    _CropOption('4:3 Landscape', 4 / 3),
    _CropOption('16:9 Wide', 16 / 9),
    _CropOption('Original', null),
  ];
  int selected = 0;
  double horizontal = .5;
  double vertical = .5;
  bool saving = false;

  ({int x, int y, int width, int height}) get crop {
    final w = widget.source.width;
    final h = widget.source.height;
    final ratio = options[selected].ratio ?? w / h;
    int cw = w;
    int ch = (cw / ratio).round();
    if (ch > h) {
      ch = h;
      cw = (ch * ratio).round().clamp(1, w);
    }
    ch = ch.clamp(1, h);
    return (
      x: ((w - cw) * horizontal).round(),
      y: ((h - ch) * vertical).round(),
      width: cw,
      height: ch,
    );
  }

  late final Uint8List preview = Uint8List.fromList(
    img.encodeJpg(
      widget.source.width > 800 || widget.source.height > 800
          ? img.copyResize(
            widget.source,
            width: widget.source.width >= widget.source.height ? 800 : null,
            height: widget.source.width < widget.source.height ? 800 : null,
          )
          : widget.source,
      quality: 85,
    ),
  );
  Uint8List cropBytes({int quality = 82}) {
    final rect = crop;
    final cropped = img.copyCrop(
      widget.source,
      x: rect.x,
      y: rect.y,
      width: rect.width,
      height: rect.height,
    );
    return Uint8List.fromList(img.encodeJpg(cropped, quality: quality));
  }

  Future<void> save() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      final bytes = cropBytes(quality: 90);
      if (!mounted) return;
      final filename = widget.file.name.replaceFirst(RegExp(r'\.[^.]+$'), '');
      Navigator.pop(
        context,
        XFile.fromData(
          bytes,
          name: '${filename}_cropped.jpg',
          mimeType: 'image/jpeg',
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to crop this image. Try a different photo.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rect = crop;
    return AlertDialog(
      title: const Text('Crop product image'),
      content: SizedBox(
        width: 430,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choose an aspect ratio and adjust the crop position.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var index = 0; index < options.length; index++)
                    ChoiceChip(
                      label: Text(options[index].title),
                      selected: selected == index,
                      onSelected:
                          saving
                              ? null
                              : (_) => setState(() {
                                selected = index;
                                horizontal = .5;
                                vertical = .5;
                              }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 280),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                ),
                child: AspectRatio(
                  aspectRatio: rect.width / rect.height,
                  child: Image.memory(
                    preview,
                    fit: BoxFit.cover,
                    alignment: Alignment(horizontal * 2 - 1, vertical * 2 - 1),
                    gaplessPlayback: true,
                  ),
                ),
              ),
              if (rect.width < widget.source.width) ...[
                const Text('Move crop left / right'),
                Slider(
                  value: horizontal,
                  onChanged:
                      saving ? null : (v) => setState(() => horizontal = v),
                ),
              ],
              if (rect.height < widget.source.height) ...[
                const Text('Move crop up / down'),
                Slider(
                  value: vertical,
                  onChanged:
                      saving ? null : (v) => setState(() => vertical = v),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: saving ? null : save,
          icon:
              saving
                  ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Icon(Icons.check),
          label: const Text('Done / Use cropped image'),
        ),
      ],
    );
  }
}
