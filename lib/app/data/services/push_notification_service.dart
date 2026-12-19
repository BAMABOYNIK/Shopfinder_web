import 'package:shopfinder/app/config/app_branding.dart';
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../../../firebase_options.dart';
import 'notification_actions.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';


@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // APNs displays the iOS alert. Android data pushes need a local notification.
  if (message.notification == null && message.data['title'] != null) {
    await PushNotificationService.instance.showMessage(message, background: true);
  }
}

@pragma('vm:entry-point')
Future<void> notificationActionBackground(NotificationResponse response) async {
  if (response.payload == null) return;
  try {
    final data = Map<String, dynamic>.from(jsonDecode(response.payload!) as Map);
    await queueNotificationAction(data, response.actionId ?? '');
  } catch (_) {}
}

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'payout_notifications',
    '${AppBranding.name} notifications',
    description: 'Payments, rewards, followed-shop offers and shop updates.',
    importance: Importance.high,
  );

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<String>? _tokenSubscription;
  String? _registeredUid;
  String? _currentToken;
  RemoteMessage? _initialMessage;

  Future<void> initialize() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await const MethodChannel('shopfinder/notification_actions').invokeMethod('preserveCategories');
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) => _handleLocalPayload(response.payload, response.actionId),
      onDidReceiveBackgroundNotificationResponse: notificationActionBackground,
    );
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await const MethodChannel('shopfinder/notification_actions').invokeMethod('restoreCategories');
    }
    await _localNotifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
    await _messaging.requestPermission(alert: true, badge: true, sound: true);
    await _messaging.setForegroundNotificationPresentationOptions(alert: false, badge: false, sound: false);

    FirebaseMessaging.onMessage.listen(showMessage);
    final launch = await _localNotifications.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true) {
      final response = launch!.notificationResponse;
      _handleLocalPayload(response?.payload, response?.actionId);
    }
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      FirebaseMessaging.onMessageOpenedApp.listen(_handleRemoteMessageTap);
      _initialMessage = await _messaging.getInitialMessage();
    }

    _authSubscription = FirebaseAuth.instance.userChanges().listen(_handleUserChanged);
    _tokenSubscription = _messaging.onTokenRefresh.listen(_handleTokenRefresh);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final initial = _initialMessage;
      _initialMessage = null;
      if (initial != null) _handleRemoteMessageTap(initial);
    });
  }

  Future<void> _handleUserChanged(User? user) async {
    final previousUid = _registeredUid;
    final token = _currentToken ?? await _messaging.getToken();
    _currentToken = token;
    if (previousUid != null && previousUid != user?.uid && token != null) {
      await _removeToken(previousUid, token);
    }
    _registeredUid = user?.uid;
    if (user != null && token != null) await _saveToken(user.uid, token);
  }

  Future<void> _handleTokenRefresh(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final oldToken = _currentToken;
    _currentToken = token;
    if (uid == null) return;
    if (oldToken != null && oldToken != token) await _removeToken(uid, oldToken);
    await _saveToken(uid, token);
  }

  Future<void> _saveToken(String uid, String token) async {
    final collection = FirebaseFirestore.instance.collection('users').doc(uid).collection('fcmTokens');
    final existing = await collection.where('token', isEqualTo: token).limit(1).get();
    if (existing.docs.isNotEmpty) {
      final last=existing.docs.first.data()['updatedAt'];
      if(last is Timestamp && DateTime.now().difference(last.toDate()).inHours<24)return;
      await existing.docs.first.reference.set({
        'platform': 'mobile',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      return;
    }
    await collection.add({
      'token': token,
      'platform': 'mobile',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _removeToken(String uid, String token) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users').doc(uid).collection('fcmTokens')
        .where('token', isEqualTo: token).get();
    if (snapshot.docs.isEmpty) return;
    final batch = FirebaseFirestore.instance.batch();
    for (final document in snapshot.docs) { batch.delete(document.reference); }
    await batch.commit();
  }

  Future<void> showMessage(RemoteMessage message, {bool background = false}) async {
    final notification = message.notification;
    final data = {...message.data};
    data['title'] = notification?.title ?? data['title'] ?? '${AppBranding.name}';
    data['body'] = notification?.body ?? data['body'] ?? 'You have a new notification.';
    final buttons = notificationButtons(data);
    final categoryId = 'campaign_${data['notificationId'] ?? message.messageId}';
    if (background) {
      await _localNotifications.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
        onDidReceiveBackgroundNotificationResponse: notificationActionBackground,
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await const MethodChannel('shopfinder/notification_actions').invokeMethod('registerCategory',
        {'identifier': categoryId, 'buttons': buttons});
    }
    await _localNotifications.show(
      (data['notificationId'] ?? message.messageId ?? data['title']).toString().hashCode & 0x7fffffff,
      data['title'].toString(), data['body'].toString(),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'payout_notifications', '${AppBranding.name} notifications',
          importance: Importance.high, priority: Priority.high,
          // Android controls the alert width and collapsed height. BigText
          // makes the entire admin message readable when expanded, without
          // cutting long messages to a fixed number of lines.
          styleInformation: BigTextStyleInformation(
            data['body'].toString(),
            contentTitle: data['title'].toString(),
          ),
          color: const Color(0xFF1565C0),
          actions: buttons.map((b) => AndroidNotificationAction(
            b['id'] as String,
            b['label'] as String,
            titleColor: const Color(0xFF1565C0),
            showsUserInterface: b['action'] == 'open_page',
            cancelNotification: true,
          )).toList(),
        ),
        iOS: DarwinNotificationDetails(categoryIdentifier: categoryId),
      ),
      payload: jsonEncode(data),
    );
  }

  void _handleLocalPayload(String? payload, [String? actionId]) {
    if (payload == null || payload.isEmpty) {
      _openNotificationsPage();
      return;
    }
    try {
      final data = Map<String, dynamic>.from(jsonDecode(payload) as Map);
      NotificationActions.instance.receive(data, actionId ?? '');
    } catch (_) {
      _openNotificationsPage();
    }
  }

  void _handleRemoteMessageTap(RemoteMessage message) => _routeFromData(message.data);

  void _routeFromData(Map<String, dynamic> data) => NotificationActions.instance.receive(data);

  void _openNotificationsPage() {
    NotificationActions.instance.receive({'route': 'notifications'});
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    await _tokenSubscription?.cancel();
  }
}
