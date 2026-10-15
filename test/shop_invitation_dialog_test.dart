import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopfinder/app/modules/customer/home_introduction/shop_invitation_overlay.dart';

void main() {
  for (final choice in <String, bool>{
    'Interesting': true,
    'Not now': false,
  }.entries) {
    testWidgets('${choice.key} returns ${choice.value}', (tester) async {
      bool? selection;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selection = await showDialog<bool>(
                    context: context,
                    builder: (_) => const ShopInvitationDialog(),
                  );
                },
                child: const Text('Show invite'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show invite'));
      await tester.pumpAndSettle();

      expect(find.text('Want to open a\nBusiness or Shop?'), findsOneWidget);
      expect(find.text('Interesting'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
      final primaryButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Interesting'),
      );
      expect(primaryButton.style?.backgroundColor?.resolve({}),
          const Color(0xFF1262ED));
      expect(primaryButton.style?.foregroundColor?.resolve({}), Colors.white);
      await tester.ensureVisible(find.text(choice.key));
      await tester.tap(find.text(choice.key));
      await tester.pumpAndSettle();

      expect(selection, choice.value);
      expect(find.byType(ShopInvitationDialog), findsNothing);
    });
  }
}
