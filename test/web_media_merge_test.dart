import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:shopfinder/app/widgets/web_product_crop_dialog.dart';
import 'package:shopfinder/app/widgets/stable_network_image.dart';
import 'package:shopfinder/app/widgets/product_video_player.dart';

void main() {
  testWidgets('crop confirms JPEG pixels and cancel discards selection', (
    tester,
  ) async {
    final file = XFile.fromData(
      img.encodePng(img.Image(width: 160, height: 120)),
      name: 'sample.png',
      mimeType: 'image/png',
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('form'))),
    );
    for (final label in ['1:1 Square', 'Original', 'Cancel']) {
      final result = showWebProductCropDialog(
        tester.element(find.text('form')),
        file,
      );
      await tester.pumpAndSettle();
      if (label != 'Cancel') {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Done / Use cropped image'));
      } else {
        await tester.tap(find.text('Cancel'));
      }
      await tester.pumpAndSettle();
      final picked = await result;
      if (label == 'Cancel') {
        expect(picked, isNull);
        continue;
      }
      final jpeg = img.decodeJpg(await picked!.readAsBytes())!;
      expect(jpeg.height, 120);
      expect(jpeg.width, label == 'Original' ? 160 : 120);
    }
  });
  testWidgets('missing image and invalid video URL yield visible feedback', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: StableNetworkImage('  '))),
    );
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
    await showProductVideoPreview(
      tester.element(find.byType(StableNetworkImage)),
      'bad',
    );
    await tester.pump();
    expect(find.text('This product video is unavailable.'), findsOneWidget);
  });
}
