import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/product_quota_service.dart';
import '../../shop_recharge/recharge_page.dart';

Future<void> showProductLimitDialog({
  required String shopId,
  required int used,
  required ShopProductQuota quota,
}) async {
  await Get.dialog<void>(
    AlertDialog(
      title: const Text('Product limit reached'),
      content: Text(
        quota.hasPaidPlan
            ? 'Your current plan allows ${quota.limit} products. '
                'You have $used products. Recharge or upgrade your plan '
                'to add more.'
            : 'You have used $used of your '
                '${ShopProductQuota.freeProductLimit} free product slots. '
                'Recharge to add more products.',
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: const Text('Not now')),
        FilledButton(
          onPressed: () {
            Get.back();
            Get.to(() => PackageSelectionPage(shopId: shopId));
          },
          child: const Text('View recharge plans'),
        ),
      ],
    ),
  );
}
