import 'dart:convert';
import 'dart:js_interop';
@JS('shopfinderEnableNotifications')
external JSPromise<JSString> _enable(JSString vapidKey);
@JS('shopfinderListenNotificationEvents')
external void _register(JSFunction callback);
Future<String?> enable(String key) async => (await _enable(key.toJS).toDart).toDart;
void initialize(Future<void> Function(Map<String, dynamic>, String) receive) {
  _register(((JSString raw) {
    final Future<JSAny?> completion = (() async {
      final event = jsonDecode(raw.toDart) as Map;
      await receive(Map<String, dynamic>.from(event['data'] as Map), event['actionId']?.toString() ?? '');
      return null;
    })();
    return completion.toJS;
  }).toJS);
}
@JS('shopfinderClearAnnouncements')
external JSPromise<JSAny?> _clear();
Future<void> clearToken()async{await _clear().toDart;}
@JS('shopfinderRestoreAnnouncements')
external JSPromise<JSString?> _restore(JSString key);
Future<String?> restore(String key)async=>(await _restore(key.toJS).toDart)?.toDart;
