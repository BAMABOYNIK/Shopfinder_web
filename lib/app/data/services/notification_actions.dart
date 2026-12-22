import 'startup_work.dart';
import 'announcement_service.dart';
import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../routes/app_routes.dart';
import 'user_global.dart';
import 'notification_web_bridge_stub.dart'
    if (dart.library.js_interop) 'notification_web_bridge.dart'
    as web;

List<Map<String, dynamic>> notificationButtons(Map<String, dynamic> data) {
  try {
    final raw = data['buttons'];
    final decoded = raw is String ? jsonDecode(raw) : raw;
    if (decoded is! List) return [];
    return decoded
        .whereType<Map>()
        .map((b) => Map<String, dynamic>.from(b))
        .where(
          (b) =>
              ['open_page', 'remind_later'].contains(b['action']) &&
              b['label'] is String &&
              (b['label'] as String).isNotEmpty,
        )
        .take(3)
        .toList();
  } catch (_) {
    return [];
  }
}

// One durable key per event avoids read/modify/write races between engines.
Future<void> queueNotificationAction(
  Map<String, dynamic> data,
  String actionId,
) async {
  final prefs = SharedPreferencesAsync();
  data = {
    ...data,
    'actionClickedAt':
        data['actionClickedAt'] ?? DateTime.now().millisecondsSinceEpoch,
  };
  final id =
      '${DateTime.now().microsecondsSinceEpoch}_${data['notificationId']}_$actionId';
  await prefs.setString(
    'notification_event_$id',
    jsonEncode({'data': data, 'actionId': actionId}),
  );
}

class NotificationActions with WidgetsBindingObserver {
  NotificationActions._();
  static final instance = NotificationActions._();
  static const _native = MethodChannel('shopfinder/notification_actions');
  late final _poller = ForegroundPoller(_poll);
  bool _busy = false;
  bool _bannerVisible = false;
  DateTime? _lastReminderCheck;
  final List<Map<String, dynamic>> _pending = [];
  bool get ready =>
      FirebaseAuth.instance.currentUser != null &&
      UserGlobal.instance.userId == FirebaseAuth.instance.currentUser?.uid &&
      UserGlobal.instance.isVerified &&
      !UserGlobal.instance.isDeleted &&
      ![
        AppRoutes.splashScreen,
        AppRoutes.loginScreen,
        AppRoutes.registerUser,
        AppRoutes.onboardingScreen,
        '',
      ].contains(Get.currentRoute);

  StreamSubscription? authWatch, reminderWatch;
  List<QueryDocumentSnapshot<Map<String, dynamic>>> reminders = [];
  void initialize() {
    if (authWatch != null) return;
    authWatch = FirebaseAuth.instance.authStateChanges().listen((user) {
      _poller.signedIn = user != null;
      reminderWatch?.cancel();
      reminders = [];
      _suppressed.clear();
      if (user == null) return;
      reminderWatch = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('notifications')
          .where('reminderPending', isEqualTo: true)
          .snapshots()
          .listen(
            (s) {
              if (FirebaseAuth.instance.currentUser?.uid != user.uid) return;
              reminders = s.docs;
              _lastReminderCheck = null;
            },
            onError: (Object e) {
              debugPrint('Reminder listener deferred: ${e.runtimeType}');
            },
          );
    });
    WidgetsBinding.instance.addObserver(this);
    web.initialize(queueNotificationAction);
    _poller.lifecycle(WidgetsBinding.instance.lifecycleState);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _poller.lifecycle(state);
    if (state == AppLifecycleState.paused) resetSession();
    if (state == AppLifecycleState.resumed) {
      _lastReminderCheck = null;
      _poll();
    }
  }

  Future<void> enableWebPush() async {
    const key = String.fromEnvironment('FIREBASE_WEB_PUSH_VAPID_KEY');
    final token = await web.enable(key);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || token == null) return;
    final collection = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('fcmTokens');
    final existing =
        await collection.where('token', isEqualTo: token).limit(1).get();
    if (existing.docs.isEmpty) {
      await collection.add({
        'token': token,
        'platform': 'web',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      await existing.docs.first.reference.update({
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await Announcements.instance.browser(token);
  }

  void receive(Map<String, dynamic> data, [String actionId = '']) {
    _pending.add({'data': data, 'actionId': actionId});
    _poll();
  }

  Future<void> _poll() async {
    if (_busy ||
        !ready ||
        !_poller.active)
      return;
    _busy = true;
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        final events = await _native.invokeMethod<List<dynamic>>('pending');
        for (final event in events ?? []) {
          final value = Map<String, dynamic>.from(event as Map);
          final data = Map<String, dynamic>.from(value['data'] as Map);
          if (data['topicKey'] == null &&
              data['userUid'] != FirebaseAuth.instance.currentUser?.uid)
            continue;
          await perform(
            data,
            value['actionId']?.toString() ?? '',
            suppress: false,
          );
          await _native.invokeMethod('ack', [value['id']]);
        }
      }
      final prefs = SharedPreferencesAsync();
      final keys = await prefs.getKeys();
      for (final key in keys.where(
        (k) => k.startsWith('notification_event_'),
      )) {
        final raw = await prefs.getString(key);
        if (raw == null) continue;
        final event = Map<String, dynamic>.from(jsonDecode(raw) as Map);
        final data = Map<String, dynamic>.from(event['data'] as Map);
        if (data['topicKey'] == null &&
            data['userUid'] != FirebaseAuth.instance.currentUser?.uid)
          continue;
        await perform(
          data,
          event['actionId']?.toString() ?? '',
          suppress: false,
        );
        await prefs.remove(key);
      }
      while (_pending.isNotEmpty && ready) {
        final event = _pending.first;
        await perform(
          Map<String, dynamic>.from(event['data'] as Map),
          event['actionId'] as String,
          suppress: event['background'] != true,
        );
        _pending.removeAt(0);
      }
      if (!_bannerVisible &&
          (_lastReminderCheck == null ||
              DateTime.now().difference(_lastReminderCheck!).inSeconds >= 60)) {
        await _showDueReminder();
        _lastReminderCheck = DateTime.now();
      }
    } catch (e) {
      debugPrint('Notification action deferred: $e');
    } finally {
      _busy = false;
    }
  }

  Future<void> perform(
    Map<String, dynamic> data,
    String actionId, {
    bool suppress = true,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || (data['userUid'] != null && data['userUid'] != uid))
      return;
    final buttons = notificationButtons(data);
    Map<String, dynamic>? selected;
    for (final button in buttons) {
      if (button['id'] == actionId) selected = button;
    }
    if (actionId.isNotEmpty && selected == null) return;
    final id = data['notificationId']?.toString();
    if (data['topicKey'] != null && id != null) {
      final service = Announcements.instance;
      if (!service.ready) throw StateError('Waiting for account preferences');
      if (!service.topics.contains(data['topicKey'])) return;
      final key = 'broadcast_reminder_${uid}_$id';
      if (selected?['action'] == 'remind_later') {
        final delay = (selected?['delayMinutes'] as num?)?.toInt() ?? 0;
        final clicked =
            int.tryParse(data['actionClickedAt']?.toString() ?? '') ??
            DateTime.now().millisecondsSinceEpoch;
        await service.prefs.setString(
          key,
          jsonEncode({
            'data': Map.of(data)..remove('createdAt'),
            'due': clicked + delay * 60000,
            'repeat': selected?['repeatMinutes'] ?? 0,
            'left': selected?['maxOccurrences'] ?? 1,
          }),
        );
        if (suppress) _suppressed.add(id);
        _lastReminderCheck = null;
        Get.snackbar('Reminder saved', 'We’ll remind you on this device.');
        return;
      }
      await service.prefs.remove(key);
      await service.mark([id]);
      final target = selected ?? data;
      if (target['route'] == 'notifications' &&
          Get.currentRoute != AppRoutes.notificationScreen)
        service.openFeed = true;
      open(target);
      return;
    }
    final ref =
        id == null || id.isEmpty
            ? null
            : FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .collection('notifications')
                .doc(id);
    if (selected?['action'] == 'remind_later') {
      final delay = (selected?['delayMinutes'] as num?)?.toInt() ?? 0;
      await ref?.update({
        'reminderPending': true,
        'reminderDueAt': Timestamp.fromDate(
          DateTime.fromMillisecondsSinceEpoch(
            int.tryParse(data['actionClickedAt']?.toString() ?? '') ??
                DateTime.now().millisecondsSinceEpoch,
          ).add(Duration(minutes: delay)),
        ),
        'reminderRepeatMinutes':
            (selected?['repeatMinutes'] as num?)?.toInt() ?? 0,
        'reminderRemaining':
            (selected?['maxOccurrences'] as num?)?.toInt() ?? 1,
        'reminderSetAt': FieldValue.serverTimestamp(),
      });
      // Avoid immediately displaying the reminder in the same foreground session.
      if (suppress) _suppressed.add(id ?? '');
      _lastReminderCheck = null;
      return;
    }
    if (ref != null) {
      try {
        await ref.update({
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
          'reminderPending': false,
        });
      } catch (e) {
        debugPrint('Unable to mark notification read: $e');
      }
    }
    open(selected ?? data);
  }

  final Set<String> _suppressed = {};
  void resetSession() {
    _suppressed.clear();
  }

  void open(Map<String, dynamic> destination) {
    if (!ready) {
      receive(destination);
      return;
    }
    final route = destination['route']?.toString();
    final shopId = destination['shopId']?.toString() ?? '';
    if ((route == 'shop_details' ||
            ((route == null || route == '/notification_screen') &&
                (destination['type']?.toString() ?? '').startsWith('shop_'))) &&
        shopId.isNotEmpty) {
      Get.toNamed(
        AppRoutes.customersShopDetails,
        arguments: {'shopId': shopId},
      );
      return;
    }
    const routes = {
      'notifications': AppRoutes.notificationScreen,
      'home': AppRoutes.userBottomNavBar,
      'profile': AppRoutes.customerViewProfile,
      'orders': AppRoutes.customerOrdersScreen,
      'rewards': AppRoutes.referralServicesScreen,
      'settings': AppRoutes.customerSettingsScreen,
    };
    final target = routes[route] ?? AppRoutes.notificationScreen;
    if (Get.currentRoute != target) Get.toNamed(target);
  }

  Future<void> _showDueReminder() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final service = Announcements.instance;
    if (service.ready) {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final key in (await service.prefs.getKeys()).where(
        (k) => k.startsWith('broadcast_reminder_${uid}_'),
      )) {
        final raw = await service.prefs.getString(key);
        if (raw == null) continue;
        final event = jsonDecode(raw) as Map;
        final value = Map<String, dynamic>.from(event['data'] as Map);
        if (!service.topics.contains(value['topicKey']) ||
            _suppressed.contains(value['notificationId']) ||
            event['due'] > now)
          continue;
        if (event['repeat'] > 0 && event['left'] > 1) {
          event['left']--;
          event['due'] = now + event['repeat'] * 60000;
          await service.prefs.setString(key, jsonEncode(event));
        } else {
          await service.prefs.remove(key);
        }
        if (!ready || service.uid != uid) return;
        _bannerVisible = true;
        Get.snackbar(
          'You asked to be reminded',
          value['title'].toString(),
          onTap: (_) => perform(value, ''),
          snackbarStatus: (status) {
            if (status == SnackbarStatus.CLOSED) _bannerVisible = false;
          },
        );
        return;
      }
    }
    // Single-field query: no composite index needed.
    final due =
        reminders.where((doc) {
            final value = doc.data()['reminderDueAt'];
            return !_suppressed.contains(doc.id) &&
                value is Timestamp &&
                !value.toDate().isAfter(DateTime.now());
          }).toList()
          ..sort(
            (a, b) => (a.data()['reminderDueAt'] as Timestamp).compareTo(
              b.data()['reminderDueAt'] as Timestamp,
            ),
          );
    if (due.isEmpty || !ready) return;
    final doc = due.first;
    final data = {...doc.data(), 'notificationId': doc.id, 'userUid': uid};
    final openButtons =
        notificationButtons(
          data,
        ).where((b) => b['action'] == 'open_page').toList();
    final remaining = (data['reminderRemaining'] as num?)?.toInt() ?? 1;
    final repeat = (data['reminderRepeatMinutes'] as num?)?.toInt() ?? 0;
    await doc.reference.update({
      'reminderPending': repeat > 0 && remaining > 1,
      'reminderRemaining': remaining > 0 ? remaining - 1 : 0,
      'reminderDueAt': Timestamp.fromDate(
        DateTime.now().add(Duration(minutes: repeat)),
      ),
    });
    _bannerVisible = true;
    Get.snackbar(
      'You asked to be reminded',
      data['title']?.toString() ?? 'Notification',
      duration: const Duration(seconds: 12),
      onTap:
          (_) => perform(
            data,
            openButtons.isEmpty ? '' : openButtons.first['id'] as String,
          ),
      mainButton: TextButton(
        onPressed: () {
          Get.closeCurrentSnackbar();
          perform(
            data,
            openButtons.isEmpty ? '' : openButtons.first['id'] as String,
          );
        },
        child: Text(
          openButtons.isEmpty ? 'Open' : openButtons.first['label'] as String,
        ),
      ),
      snackbarStatus: (status) {
        if (status == SnackbarStatus.CLOSED) _bannerVisible = false;
      },
    );
  }

  void dispose() {
    authWatch?.cancel();
    reminderWatch?.cancel();
    authWatch = reminderWatch = null;
    _poller.signedIn = false;
    WidgetsBinding.instance.removeObserver(this);
  }
}
