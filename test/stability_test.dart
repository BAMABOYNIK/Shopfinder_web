import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/data/models/user_model.dart';
import 'package:shopfinder/app/modules/shop_recharge/recharge_page.dart';
import 'package:shopfinder/app/utils/document_id.dart';
import 'package:shopfinder/app/widgets/form_controller_state.dart';

class _Fields extends GetxController {
  final email = TextEditingController();
  int closes = 0;

  @override
  void onClose() {
    closes++;
    email.dispose();
    super.onClose();
  }
}

class _Form extends StatefulWidget {
  const _Form({super.key});

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends FormControllerState<_Form, _Fields> {
  @override
  _Fields createController() => _Fields();

  @override
  Widget build(BuildContext context) => TextField(controller: controller.email);
}

void main() {
  test('rejects invalid IDs before building document references', () {
    for (final id in <String?>[null, '', '  ', '.', '..', '/a', 'a/b', '__x__',
      List.filled(501, '₹').join()]) {
      expect(validDocumentId(id), isFalse);
      expect(() => requireDocumentId(id), throwsArgumentError);
    }
    for (final id in ['SHOP_123', 'दुकान', List.filled(500, '₹').join()]) {
      expect(requireDocumentId(id), id);
    }
  });

  test('missing or malformed shop links cannot create a document path', () {
    for (final value in <Object?>[null, '', '  ', 'a/b', 123]) {
      expect(UserModel.fromMap({'userId': 'u', 'shopId': value}).shopId, isNull);
    }
    expect(UserModel.fromMap({'userId': 'u', 'shopId': 's'}).shopId, 's');
  });

  testWidgets('invalid package routes can render without Firebase', (tester) async {
    for (final id in ['', '  ', 'bad/path']) {
      await tester.pumpWidget(MaterialApp(
        home: PackageSelectionPage(key: ValueKey(id), shopId: id),
      ));
      expect(find.text('Shop unavailable'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('overlapping forms close independently and reopen cleanly', (tester) async {
    final first = GlobalKey<_FormState>();
    final second = GlobalKey<_FormState>();
    Widget forms(bool showFirst) => MaterialApp(
      home: Scaffold(body: Column(children: [
        if (showFirst) _Form(key: first),
        _Form(key: second),
      ])),
    );
    await tester.pumpWidget(forms(true));
    final old = first.currentState!.controller;
    final live = second.currentState!.controller;
    expect(identical(old, live), isFalse);
    old.email.text = 'old';
    await tester.pumpWidget(forms(false));
    expect(old.closes, 1);
    expect(live.closes, 0);
    await tester.enterText(find.byType(TextField), 'live');
    await tester.pumpWidget(forms(true));
    expect(first.currentState!.controller.email.text, isEmpty);
    expect(second.currentState!.controller.email.text, 'live');
    await tester.pumpWidget(const SizedBox.shrink());
    expect(live.closes, 1);
    expect(old.closes, 1);
    expect(tester.takeException(), isNull);
  });
}
