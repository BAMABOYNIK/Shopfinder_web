import 'package:shopfinder/app/widgets/form_controller_state.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'shop_follower_notification_controller.dart';

class ShopFollowerNotificationSheet extends StatefulWidget {
  const ShopFollowerNotificationSheet({super.key});

  static Future<void> show(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ShopFollowerNotificationSheet(),
    );
  }

  @override
  State<ShopFollowerNotificationSheet> createState() => _ShopFollowerNotificationSheetState();
}

class _ShopFollowerNotificationSheetState
    extends FormControllerState<ShopFollowerNotificationSheet, ShopFollowerNotificationController> {
  @override
  ShopFollowerNotificationController createController() => ShopFollowerNotificationController();

  ShopFollowerNotificationController get c => controller;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    c.sheetIsCurrent = () => route?.isCurrent == true;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Notify followers', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            Obx(()=>c.followers.value==null?const SizedBox.shrink():Text('${c.followers.value} followers · updated every 15 minutes on demand')),
            const SizedBox(height: 6),
            Obx(() => Text(
              c.isLoadingAllowance.value
                  ? 'Checking package allowance…'
                  : '${c.remaining} of ${c.limit.value} package notifications remaining',
              style: TextStyle(color: Colors.grey.shade700),
            )),
            const SizedBox(height: 16),
            Obx(() => DropdownButtonFormField<String>(
              value: c.type.value,
              decoration: const InputDecoration(labelText: 'Notification type', border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'shop_update', child: Text('Shop update')),
                DropdownMenuItem(value: 'shop_offer', child: Text('Offer / discount')),
                DropdownMenuItem(value: 'shop_new_product', child: Text('New product')),
                DropdownMenuItem(value: 'shop_restock', child: Text('Restock')),
                DropdownMenuItem(value: 'shop_announcement', child: Text('Announcement')),
              ],
              onChanged: (value) { if (value != null) c.type.value = value; },
            )),
            const SizedBox(height: 12),
            TextField(
              controller: c.titleController,
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: c.messageController,
              maxLength: 250,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Message', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            Obx(() => FilledButton.icon(
              onPressed: c.isSending.value || c.remaining <= 0 ? null : c.send,
              icon: c.isSending.value
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.campaign_outlined),
              label: const Text('Send to followers'),
            )),
          ],
        ),
      ),
    );
  }
}
