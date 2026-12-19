import '../../../data/services/announcement_service.dart';
import 'announcement_tab.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../utils/app_colors.dart';
import 'notification_controller.dart';
import '../../../data/services/notification_actions.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  late final int initial;
  int window = 30;
  late Stream<QuerySnapshot<Map<String, dynamic>>> inbox;
  @override
  void initState() {
    super.initState();
    inbox = Get.find<NotificationController>().notificationsStream(window);
    initial = Announcements.instance.openFeed ? 1 : 0;
    Announcements.instance.openFeed = false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NotificationController>();

    return DefaultTabController(
      length: 2,
      initialIndex: initial,
      child: Container(
        decoration: BoxDecoration(gradient: AppColors.appBackgroundGradient),
        child: Scaffold(
          backgroundColor: Colors.white, //Colors.transparent,
          appBar: AppBar(
            bottom: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
              tabs: [Tab(text: 'Personal'), Tab(text: 'Announcements')],
            ),
            leading: const BackButton(color: Colors.white),
            title: const Text(
              'Notifications',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            backgroundColor: AppColors.success.withOpacity(0.80),
            foregroundColor: Colors.white,
            actions: [
              if (kIsWeb)
                IconButton(
                  icon: const Icon(Icons.notifications_active),
                  tooltip: 'Enable browser notifications',
                  onPressed: () async {
                    try {
                      await NotificationActions.instance.enableWebPush();
                      Get.snackbar(
                        'Notifications enabled',
                        'This browser can now receive notifications.',
                      );
                    } catch (e) {
                      Get.snackbar(
                        'Unable to enable notifications',
                        e.toString(),
                      );
                    }
                  },
                ),
              Builder(
                builder: (context) {
                  final tabs = DefaultTabController.of(context);
                  return ListenableBuilder(
                    listenable: tabs,
                    builder:
                        (context, _) =>
                            tabs.index == 1
                                ? const SizedBox.shrink()
                                : IconButton(
                                  tooltip:
                                      'Mark all personal notifications read',
                                  onPressed: controller.markAllAsRead,
                                  icon: const Icon(Icons.done_all),
                                ),
                  );
                },
              ),
            ],
          ),
          body: TabBarView(
            children: [
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: inbox,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text('Unable to load notifications.'),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_none,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 12),
                          Text('No notifications yet'),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(2, 12, 2, 12),
                    itemCount: docs.length + (docs.length == window ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 5),
                    itemBuilder: (context, index) {
                      if (index == docs.length)
                        return TextButton(
                          onPressed:
                              () => setState(() {
                                window += 30;
                                inbox = controller.notificationsStream(window);
                              }),
                          child: const Text('Show earlier notifications'),
                        );
                      /* final doc = docs[index];
                final data = doc.data();
                final isRead = data['isRead'] == true;
                final timestamp = data['createdAt'] as Timestamp?;
                final dateText = timestamp == null
                    ? 'Just now'
                    : DateFormat('dd MMM yyyy, hh:mm a')
                        .format(timestamp.toDate().toLocal());*/
                      final doc = docs[index];
                      final data = doc.data();
                      final isRead = data['isRead'] == true;

                      final timestamp = data['createdAt'] as Timestamp?;
                      final DateTime? dateTime = timestamp?.toDate().toLocal();

                      // DATE - LEFT SIDE
                      final String dateText =
                          dateTime == null
                              ? 'Just now'
                              : DateFormat('dd MMM yyyy').format(dateTime);

                      // TIME - RIGHT SIDE
                      final String timeText =
                          dateTime == null
                              ? ''
                              : DateFormat('hh:mm a').format(dateTime);

                      return /*InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => NotificationActions.instance.perform({...data, 'notificationId': doc.id}, ''),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: isRead ? Colors.white.withOpacity(0.86) : Colors.white,
                      borderRadius: BorderRadius.circular(7),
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
                              if (notificationButtons(data).isNotEmpty) ...[
                                const SizedBox(height: 8),
                                LayoutBuilder(builder: (context, constraints) => Wrap(
                                  spacing: 4,
                                  runSpacing: 2,
                                  children: notificationButtons(data).map((button) =>
                                    ConstrainedBox(
                                      // Let action text wrap and card height grow
                                      // instead of overflowing narrow phones.
                                      constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                                      child: TextButton(
                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(0xFF1565C0),
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                          tapTargetSize: MaterialTapTargetSize.padded,
                                        ),
                                        onPressed: () async {
                                          try {
                                            await NotificationActions.instance.perform(
                                              {...data, 'notificationId': doc.id}, button['id'] as String);
                                            if (button['action'] == 'remind_later') {
                                              Get.snackbar('Reminder saved',
                                                'We will remind you when you return after it is due.');
                                            }
                                          } catch (_) {
                                            Get.snackbar('Unable to save', 'Please try again.');
                                          }
                                        },
                                        child: Text(button['label'] as String,
                                          textAlign: TextAlign.center, softWrap: true),
                                      ),
                                    )).toList(),
                                )),
                              ],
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
                );*/ InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap:
                            () => NotificationActions.instance.perform({
                              ...data,
                              'notificationId': doc.id,
                            }, ''),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                          decoration: BoxDecoration(
                            color:
                                isRead
                                    ? Colors.white.withOpacity(0.86)
                                    : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            // BLUE BORDER - 2dp
                            border: Border.all(
                              color:
                                  isRead
                                      ? Colors
                                          .blue //Color(0xFF667980)
                                      : const Color(0xFF33E350),
                              width: 3.5,
                            ),
                            /* border: Border.all(
                          color: isRead
                              ? Colors.grey.shade200
                              : AppColors.success.withOpacity(0.55),
                        ),*/
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // =====================================
                              // TOP HEADER ROW - FIXED HEIGHT 20
                              // =====================================

                              /* SizedBox(
                            height: 20,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [

                                // SMALL CIRCULAR AVATAR
                                CircleAvatar(
                                  radius: 10,
                                  backgroundColor:
                                  AppColors.success.withOpacity(0.13),
                                  child: Icon(
                                    data['type'] == 'payout_completed' ||
                                        data['type'] == 'payout_failed'
                                        ? Icons.account_balance_wallet_rounded
                                        : Icons.notifications_rounded,
                                    size: 12,
                                    color: AppColors.success,
                                  ),
                                ),

                                const SizedBox(width: 7),

                                // DATE - LEFT SIDE
                                Expanded(
                                  child: Text(
                                    dateText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ),

                                // TIME - RIGHT CORNER
                                if (timeText.isNotEmpty)
                                  Text(
                                    timeText,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                              ],
                            ),
                          ),*/
                              SizedBox(
                                height: 20,
                                child: Row(
                                  children: [
                                    // SMALL CIRCULAR AVATAR
                                    CircleAvatar(
                                      radius: 10,
                                      backgroundColor: AppColors.success
                                          .withOpacity(0.13),
                                      child: Icon(
                                        data['type'] == 'payout_completed' ||
                                                data['type'] == 'payout_failed'
                                            ? Icons
                                                .account_balance_wallet_rounded
                                            : Icons.notifications_rounded,
                                        size: 12,
                                        color: AppColors.success,
                                      ),
                                    ),

                                    const SizedBox(width: 7),

                                    // DATE - LEFT
                                    Expanded(
                                      child: Text(
                                        dateText,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade600,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),

                                    // TIME - RIGHT
                                    Text(
                                      timeText,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: 7),

                              // =====================================
                              // NOTIFICATION TITLE
                              // =====================================

                              /* Row(
                            children: [
                              Expanded(
                                child: Text(
                                  data['title']?.toString() ?? 'Notification',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isRead
                                        ? FontWeight.w600
                                        : FontWeight.bold,
                                    color: const Color(0xFF263238),
                                  ),
                                ),
                              ),

                              if (!isRead)
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),

                          const SizedBox(height: 4),

                          // =====================================
                          // NOTIFICATION MESSAGE
                          // =====================================

                          Text(
                            data['message']?.toString() ?? '',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade700,
                              height: 1.35,
                            ),
                          ),*/
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  //Ā vertical: 5,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // NOTIFICATION TITLE
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            data['title']?.toString() ??
                                                'Notification',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight:
                                                  isRead
                                                      ? FontWeight.w600
                                                      : FontWeight.bold,
                                              color: const Color(0xFF263238),
                                            ),
                                          ),
                                        ),

                                        if (!isRead)
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: const BoxDecoration(
                                              color: Colors.red,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),

                                    const SizedBox(height: 5),

                                    // NOTIFICATION MESSAGE
                                    Text(
                                      data['message']?.toString() ?? '',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey.shade700,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // =====================================
                              // NOTIFICATION ACTION BUTTONS
                              // =====================================

                              /*  if (notificationButtons(data).isNotEmpty) ...[
                            const SizedBox(height: 3),

                            LayoutBuilder(
                              builder: (context, constraints) => Wrap(
                                spacing: 4,
                                runSpacing: 2,
                                children: notificationButtons(data).map((button) {
                                  return ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: constraints.maxWidth,
                                    ),
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        foregroundColor: const Color(0xFF1565C0),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        minimumSize: const Size(0, 30),
                                        tapTargetSize: MaterialTapTargetSize.padded,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: () async {
                                        try {
                                          await NotificationActions.instance.perform(
                                            {
                                              ...data,
                                              'notificationId': doc.id,
                                            },
                                            button['id'] as String,
                                          );

                                          if (button['action'] == 'remind_later') {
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
                                        button['label'] as String,
                                        textAlign: TextAlign.center,
                                        softWrap: true,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ],*/
                              // =====================================
                              // ULTRA COMPACT NOTIFICATION BUTTONS
                              // =====================================
                              if (notificationButtons(data).isNotEmpty) ...[
                                const SizedBox(height: 5),

                                LayoutBuilder(
                                  builder:
                                      (context, constraints) => Wrap(
                                        spacing: 10,
                                        runSpacing: 3,
                                        alignment: WrapAlignment.start,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,

                                        children:
                                            notificationButtons(data).map((
                                              button,
                                            ) {
                                              return ConstrainedBox(
                                                constraints: BoxConstraints(
                                                  maxWidth:
                                                      constraints.maxWidth,
                                                ),

                                                child: TextButton(
                                                  style: TextButton.styleFrom(
                                                    foregroundColor:
                                                        const Color(0xFF1565C0),

                                                    // LIGHT BLUE BUTTON BACKGROUND
                                                    // backgroundColor: const Color(0xFFEAF4FF),

                                                    // VERY SMALL BUTTON PADDING
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 1,
                                                        ),

                                                    // COMPACT BUTTON HEIGHT
                                                    minimumSize: const Size(
                                                      0,
                                                      28,
                                                    ),

                                                    // REMOVE EXTRA TOUCH TARGET SPACE
                                                    tapTargetSize:
                                                        MaterialTapTargetSize
                                                            .shrinkWrap,

                                                    visualDensity:
                                                        VisualDensity.compact,

                                                    /* shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(6),
                                          side: const BorderSide(
                                            color: Color(0xFFBBDEFB),
                                            width: 0.8,
                                          ),
                                        ),*/
                                                  ),

                                                  onPressed: () async {
                                                    try {
                                                      await NotificationActions
                                                          .instance
                                                          .perform(
                                                            {
                                                              ...data,
                                                              'notificationId':
                                                                  doc.id,
                                                            },
                                                            button['id']
                                                                as String,
                                                          );

                                                      if (button['action'] ==
                                                          'remind_later') {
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
                                                    button['label'] as String,
                                                    textAlign: TextAlign.center,
                                                    softWrap: true,
                                                    style: const TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      height: 1.1,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                      ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const AnnouncementTab(),
            ],
          ),
        ),
      ),
    );
  }
}
