import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/config/app_branding.dart';

void main() {
  test('Monomart is the app display name', () {
    expect(AppBranding.name, 'Monomart');
    expect(AppBranding.appBaseUrl, startsWith('https://'));
  });

  testWidgets('A Flutter application displays the Monomart title', (tester) async {
    await tester.pumpWidget(const MaterialApp(title: AppBranding.name, home: SizedBox()));
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Monomart');
  });
}
