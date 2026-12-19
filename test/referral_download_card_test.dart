import 'package:shopfinder/app/config/app_branding.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shopfinder/app/modules/customer/referral_services_screen/referral_card_jpeg.dart';
import 'package:shopfinder/app/modules/customer/referral_services_screen/referral_download_card.dart';
import 'package:shopfinder/app/utils/app_colors.dart';

const testCode = 'AB12CD34';
const testLink = 'https://shopapp-cf253.web.app/register?ref_code=AB12CD34';

Widget showCard({required bool hasShop, required String name, String code = testCode}) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: ReferralDownloadCard(
          hasShop: hasShop,
          displayName: name,
          referralCode: code,
          referralLink: code.isEmpty ? '' : testLink,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('User card has name, blue theme, white frame and download action', (tester) async {
    await tester.pumpWidget(showCard(hasShop: false, name: 'Anjali'));
    expect(find.text(AppBranding.name), findsOneWidget);
    expect(find.text('Anjali'), findsOneWidget);
    expect(find.text('Welcome to,'), findsNothing);
    expect(find.text('Referral Code: $testCode'), findsOneWidget);
    expect(find.text('Download QR Card'), findsOneWidget);
    final frame = tester.widget<Container>(
      find.byKey(const ValueKey('referral_card_white_frame')),
    );
    expect(frame.color, Colors.white);
    expect(find.byType(QrImageView),findsOneWidget);
    expect(tester.widget<ReferralDownloadCard>(find.byType(ReferralDownloadCard)).referralLink, testLink);
  });

  testWidgets('Shop card displays Welcome to and actual shop name', (tester) async {
    await tester.pumpWidget(showCard(hasShop: true, name: 'Fresh Bazaar'));
    expect(find.text('Welcome to,'), findsOneWidget);
    expect(find.text('Fresh Bazaar'), findsOneWidget);
    final blueContainers = tester.widgetList<Container>(find.byType(Container)).where(
      (c) => c.decoration is BoxDecoration &&
          (c.decoration! as BoxDecoration).color == AppColors.primary,
    );
    expect(blueContainers, isNotEmpty);
  });

  testWidgets('No fabricated QR when referral code is missing', (tester) async {
    await tester.pumpWidget(showCard(hasShop: false, name: 'Anjali', code: ''));
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Download QR Card'), findsNothing);
    expect(find.textContaining('referral code loads'), findsOneWidget);
  });

  test('JPEG encoder generates real decodable JPEG bytes', () {
    final sample = img.Image(width: 48, height: 48);
    img.fill(sample, color: img.ColorRgb8(255, 255, 255));
    final png = Uint8List.fromList(img.encodePng(sample));
    final jpeg = encodeReferralCardJpeg(png);
    expect(jpeg[0], 0xFF);
    expect(jpeg[1], 0xD8);
    expect(img.decodeJpg(jpeg), isNotNull);
  });
}
