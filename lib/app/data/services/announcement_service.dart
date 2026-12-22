import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'notification_web_bridge_stub.dart'
    if (dart.library.js_interop) 'notification_web_bridge.dart'
    as web;

String shopTopic(String id) =>
    'shop_' + base64Url.encode(utf8.encode(id)).replaceAll('=', '');
Set<String> audience(String role, Map<String, bool> shops) => {
  'monomart_all',
  if (['BOTH', 'CUSTOMER'].contains(role.toUpperCase())) 'monomart_customers',
  if (['BOTH', 'SHOPKEEPER'].contains(role.toUpperCase()))
    'monomart_shopkeepers',
  for (final id in (shops.keys.toList()..sort()))
    if (shops[id]!) shopTopic(id),
};

typedef Post = QueryDocumentSnapshot<Map<String, dynamic>>;

class Announcements extends ChangeNotifier {
  static final instance = Announcements._();
  Announcements._();
  final prefs = SharedPreferencesAsync();
  final db = FirebaseFirestore.instance;
  String? uid, role, webToken;
  Map<String, Map<String, dynamic>>? shops;
  Set<String> topics = {};
  StreamSubscription? profile, following;
  Timer? retry;
  bool busy = false, pending = false, openFeed = false;
  int delay = 5, revision = 0;
  List<Post> cache = [];
  int cachedAt = 0;
  bool cachedMore = false;
  bool get ready => role != null && shops != null;
  void invalidate() {
    revision++;
    cache = [];
    cachedAt = 0;
  }

  bool _started = false;
  void start() {
    if (_started) return;
    _started = true;
    FirebaseAuth.instance.authStateChanges().listen((user) {
      profile?.cancel();
      following?.cancel();
      final id = uid = user?.uid;
      role = null;
      shops = null;
      topics = {};
      webToken = null;
      invalidate();
      notifyListeners();
      if (id == null) {
        sync();
        return;
      }
      final ref = db.collection('users').doc(id);
      profile = ref.snapshots().listen((s) {
        if (uid != id) return;
        final d = s.data();
        role =
            d == null || d['isDeleted'] == true || d['is_deleted'] == true
                ? ''
                : (d['role'] ?? 'CUSTOMER').toString();
        update();
      }, onError: error);
      following = ref.collection('followedShops').snapshots().listen((s) {
        if (uid != id) return;
        shops = {for (final d in s.docs) d.id: d.data()};
        update();
      }, onError: error);
    });
    if (!kIsWeb)
      FirebaseMessaging.instance.onTokenRefresh.listen((_) {
        sync();
      });
  }

  void error(Object e) {
    debugPrint('Alert sync deferred: ${e.runtimeType}');
  }

  void update() {
    if (!ready) return;
    final next =
        role!.isEmpty
            ? <String>{}
            : audience(role!, {
              for (final e in shops!.entries)
                e.key: e.value['notificationsEnabled'] == true,
            });
    if (!setEquals(next, topics)) {
      invalidate();
      topics = next;
      sync();
    }
    notifyListeners();
  }

  Future<void> mute(String shop, bool muted) async {
    final id = uid;
    if (id == null || shops?[shop] == null) return;
    final b = db.batch();
    final value = {'notificationsEnabled': !muted};
    b.update(db.doc('users/$id/followedShops/$shop'), value);
    b.update(db.doc('shops/$shop/followers/$id'), value);
    await b.commit();
  }

  Future<void> browser(String token) async {
    webToken = token;
    await prefs.setBool('web_push_enabled', true);
    sync();
  }

  void sync() {
    pending = true;
    if (!busy) unawaited(drain());
  }

  Future<void> drain() async {
    busy = true;
    retry?.cancel();
    try {
      while (pending) {
        pending = false;
        if (uid != null && !ready) continue;
        final rev = revision;
        final wanted = topics.take(1990).toSet();
        final known =
            (await prefs.getStringList('announcement_topics') ?? []).toSet();
        if (rev != revision) {
          pending = true;
          continue;
        }
        if (kIsWeb) {
          if (await prefs.getBool('web_push_enabled') != true) continue;
          if (uid == null) {
            await web.clearToken();
            await prefs.remove('web_push_enabled');
            await prefs.remove('announcement_topics');
            await prefs.remove('announcement_token');
            continue;
          }
          if (webToken == null) {
            const key = String.fromEnvironment('FIREBASE_WEB_PUSH_VAPID_KEY');
            final token = await web.restore(key);
            if (token == null || rev != revision) continue;
            final ref = db.collection('users/$uid/fcmTokens');
            if ((await ref.where('token', isEqualTo: token).limit(1).get())
                .docs
                .isEmpty) {
              await ref.add({
                'token': token,
                'platform': 'web',
                'createdAt': FieldValue.serverTimestamp(),
                'updatedAt': FieldValue.serverTimestamp(),
              });
            }
            if (rev != revision) continue;
            webToken = token;
          }
        }
        if (wanted.isEmpty && known.isEmpty) continue;
        final token =
            kIsWeb ? webToken : await FirebaseMessaging.instance.getToken();
        if (token == null) throw StateError('Waiting for push token');
        final force = await prefs.getString('announcement_token') != token;
        for (final add in [false, true]) {
          final delta =
              (add
                      ? (force ? wanted : wanted.difference(known))
                      : known.difference(wanted))
                  .toList();
          final step = kIsWeb ? 10 : 1;
          for (int i = 0; i < delta.length; i += step) {
            if (rev != revision) {
              pending = true;
              break;
            }
            final batch = delta.skip(i).take(step).toList();
            if (kIsWeb) {
              await FirebaseFunctions.instance
                  .httpsCallable('syncBrowserAnnouncementTopics')
                  .call({'token': token, 'subscribe': add, 'topics': batch});
            } else if (add) {
              await FirebaseMessaging.instance.subscribeToTopic(batch.single);
            } else {
              await FirebaseMessaging.instance.unsubscribeFromTopic(
                batch.single,
              );
            }
            if (add) {
              known.addAll(batch);
            } else {
              known.removeAll(batch);
            }
            await prefs.setStringList('announcement_topics', known.toList());
          }
        }
        if (rev == revision) {
          await prefs.setString('announcement_token', token);
          delay = 5;
        }
      }
    } catch (e) {
      error(e);
      retry = Timer(Duration(seconds: delay), sync);
      delay = (delay * 2).clamp(5, 600);
    } finally {
      busy = false;
      if (pending) sync();
    }
  }

  Future<void> mark(Iterable<String> ids) async {
    final key = 'announcement_read_$uid';
    final old = await prefs.getStringList(key) ?? [];
    await prefs.setStringList(key, {...ids, ...old}.take(3000).toList());
    notifyListeners();
  }
}
