let notificationCallback;
let draining = false;
async function drainNotificationEvents() {
  if (!notificationCallback || draining) return;
  draining = true;
  try {
    const events = await notificationStore('readonly', s => s.getAll());
    for (const event of events) {
      // Flutter persists the event before we remove it from the worker inbox.
      await notificationCallback(JSON.stringify(event));
      await notificationStore('readwrite', s => s.delete(event.id));
    }
  } catch (e) { console.warn('Notification events deferred', e); }
  finally { draining = false; }
}
window.shopfinderListenNotificationEvents = callback => {
  notificationCallback = callback;
  // Restore foreground delivery after a page reload without prompting again.
  if ('serviceWorker' in navigator && 'Notification' in window && Notification.permission === 'granted') {
    navigator.serviceWorker.getRegistration('firebase-cloud-messaging-push-scope').then(registration => {
      if (registration) setupForegroundNotifications(registration);
    }).catch(e => console.warn('Foreground push setup deferred', e));
  }
  navigator.serviceWorker?.addEventListener('message', drainNotificationEvents);
  window.addEventListener('focus', drainNotificationEvents);
  setInterval(drainNotificationEvents, 3000);
  drainNotificationEvents();
};
window.shopfinderEnableNotifications = async vapidKey => {
  if (!('serviceWorker' in navigator) || !('Notification' in window)) throw Error('This browser does not support push notifications.');
  vapidKey ||= window.SHOPFINDER_WEB_PUSH_VAPID_KEY;
  if (!vapidKey) throw Error('Web push VAPID key is not configured.');
  const permission = Notification.permission === 'granted' ? 'granted' : await Notification.requestPermission();
  if (permission !== 'granted') throw Error('Notification permission was not granted.');
  const registration = await navigator.serviceWorker.register('firebase-messaging-sw.js', {scope: 'firebase-cloud-messaging-push-scope'});
  await new Promise(resolve => {
    if (registration.active) return resolve();
    const worker = registration.installing || registration.waiting;
    worker.addEventListener('statechange', () => { if (worker.state === 'activated') resolve(); });
  });
  return setupForegroundNotifications(registration).getToken({vapidKey, serviceWorkerRegistration: registration});
};
function setupForegroundNotifications(registration) {
  const app = firebase.apps.length ? firebase.app() : firebase.initializeApp({
    apiKey: 'AIzaSyBohbJS70muL3tOf39cn9Bl9PCGVpeesfg', appId: '1:901342845910:web:c38d41a7d184010265a277',
    messagingSenderId: '901342845910', projectId: 'shopapp-cf253', authDomain: 'shopapp-cf253.firebaseapp.com'});
  const messaging = firebase.messaging(app);
  if (!window.shopfinderForegroundPush) {
    window.shopfinderForegroundPush = messaging.onMessage(payload => registration.showNotification(
      payload.data?.title || payload.notification?.title || window.APP_BRANDING_NAME, notificationOptions({...payload.data, body: payload.data?.body || payload.notification?.body || ''})));
  }
  return messaging;
}
window.shopfinderClearAnnouncements = async () => {
  if (!('serviceWorker' in navigator)) return;
  const r=await navigator.serviceWorker.getRegistration('firebase-cloud-messaging-push-scope');
  if(r)await setupForegroundNotifications(r).deleteToken();
};
window.shopfinderRestoreAnnouncements = async key => {
  if(!('Notification' in window)||Notification.permission!=='granted') return null;
  return window.shopfinderEnableNotifications(key);
};
