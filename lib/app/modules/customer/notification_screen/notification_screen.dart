import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../utils/app_colors.dart';
import 'notification_controller.dart';
import '../../../data/services/notification_actions.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NotificationController>();

    return Container(
      decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Notifications'),
          backgroundColor: AppColors.success.withOpacity(0.65),
          foregroundColor: Colors.white,
          actions: [
            if (kIsWeb) IconButton(icon: const Icon(Icons.notifications_active), tooltip: 'Enable browser notifications',
              onPressed: () async {
                try { await NotificationActions.instance.enableWebPush(); Get.snackbar('Notifications enabled', 'This browser can now receive notifications.'); }
                catch (e) { Get.snackbar('Unable to enable notifications', e.toString()); }
              }),
            TextButton(
              onPressed: controller.markAllAsRead,
              child: const Text(
                'Mark all read',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: controller.notificationsStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return const Center(child: Text('Unable to load notifications.'));
            }

            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notifications_none, size: 64, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('No notifications yet'),
                  ],
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final doc = docs[index];
                final data = doc.data();
                final isRead = data['isRead'] == true;
                final timestamp = data['createdAt'] as Timestamp?;
                final dateText = timestamp == null
                    ? 'Just now'
                    : DateFormat('dd MMM yyyy, hh:mm a')
                        .format(timestamp.toDate().toLocal());

                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => NotificationActions.instance.perform({...data, 'notificationId': doc.id}, ''),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isRead ? Colors.white.withOpacity(0.86) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isRead
                            ? Colors.grey.shade200
                            : AppColors.success.withOpacity(0.55),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.success.withOpacity(0.13),
                          child: Icon(
                            data['type'] == 'payout_completed' ||
                                    data['type'] == 'payout_failed'
                                ? Icons.account_balance_wallet
                                : Icons.notifications,
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      data['title']?.toString() ?? 'Notification',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: isRead
                                            ? FontWeight.w600
                                            : FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (!isRead)
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                data['message']?.toString() ?? '',
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                             /* if (notificationButtons(data).isNotEmpty)
                                Wrap(spacing: 8, children: notificationButtons(data).map((b) => TextButton(
                                  onPressed: () async {
                                    try {
                                      await NotificationActions.instance.perform({...data, 'notificationId': doc.id}, b['id'] as String);
                                      if (b['action'] == 'remind_later') Get.snackbar('Reminder saved', 'We will remind you when you return after it is due.');
                                    } catch (_) { Get.snackbar('Unable to save', 'Please try again.'); }
                                  }, child: Text(b['label'] as String))).toList()),*/

                              if (notificationButtons(data).isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    alignment: WrapAlignment.start,
                                    children: notificationButtons(data).map((b) {
                                      return TextButton(
                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(0xFF1565C0),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          minimumSize: const Size(0, 36),
                                        ),
                                        onPressed: () async {
                                          try {
                                            await NotificationActions.instance.perform(
                                              {
                                                ...data,
                                                'notificationId': doc.id,
                                              },
                                              b['id'] as String,
                                            );

                                            if (b['action'] == 'remind_later') {
                                              Get.snackbar(
                                                'Reminder saved',
                                                'We will remind you when you return after it is due.',
                                              );
                                            }
                                          } catch (_) {
                                            Get.snackbar(
                                              'Unable to save',
                                              'Please try again.',
                                            );
                                          }
                                        },
                                        child: Text(
                                          b['label'] as String,
                                          softWrap: true,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),

                              const SizedBox(height: 8),
                              Text(
                                dateText,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
