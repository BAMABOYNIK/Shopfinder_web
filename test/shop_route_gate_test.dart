import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shopfinder/app/data/models/shop_model.dart';
import 'package:shopfinder/app/modules/customer/customer_widgets/customer_recharge_gate.dart';
import 'package:shopfinder/app/routes/app_routes.dart';

void main() {
  testWidgets('Shop route passes the correct ID to the server eligibility gate', (
    tester,
  ) async {
    const id = 'SHOP1BBIMTHD';
    final route = AppRoutes.routes.singleWhere(
      (page) => page.name == AppRoutes.customersShopDetails,
    );
    // Inspect the real route factory without mounting Firestore or making reads.
    late CustomerRechargeGate gate;
    await tester.pumpWidget(
      GetMaterialApp(
        home: const Scaffold(),
        getPages: [
          GetPage(
            name: route.name,
            page: () {
              gate = route.page() as CustomerRechargeGate;
              return const Scaffold();
            },
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    for (final argument in <Object>[
      ShopModel(shopId: id),
      id,
      {'shopId': id},
      {},
    ]) {
      Get.toNamed(route.name, arguments: argument);
      await tester.pumpAndSettle();
      expect(
        gate.shopId,
        argument is Map && argument.isEmpty ? isNull : equals(id),
      );
      Get.back();
      await tester.pumpAndSettle();
    }
  });
}
