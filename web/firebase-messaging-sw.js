importScripts('notification-store.js');
importScripts('app_branding.js');
// Register before loading FCM; only handle notifications created by our worker.
self.addEventListener('notificationclick', event => {
  const notificationData = event.notification.data?.FCM_MSG?.data || event.notification.data;
  if (!notificationData?.notificationId && !notificationData?.route) return;
  event.stopImmediatePropagation();
  event.notification.close();
  event.waitUntil((async () => {
    const data = {...notificationData, actionClickedAt: Date.now()};
    let buttons = [];
    try { buttons = JSON.parse(data.buttons || '[]'); } catch (_) {}
    const button = buttons.find(b => b.id === event.action);
    const id = `${Date.now()}_${Math.random()}`;
    await notificationStore('readwrite', s => s.put({id, data, actionId: event.action || ''}));
    // Remind Later closes the notification without opening the website.
    if (button?.action === 'remind_later') return;
    const pages = await clients.matchAll({type: 'window', includeUncontrolled: true});
    const page = pages.find(p => p.url.startsWith(new URL('./', self.location.href).href));
    if (page) { await page.focus(); page.postMessage({type: 'notification-events-ready'}); }
    else await clients.openWindow(new URL('./', self.location.href).href);
  })());
});
importScripts('https://www.gstatic.com/firebasejs/10.13.2/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/10.13.2/firebase-messaging-compat.js');
firebase.initializeApp({apiKey: 'AIzaSyBohbJS70muL3tOf39cn9Bl9PCGVpeesfg',
  appId: '1:901342845910:web:c38d41a7d184010265a277', messagingSenderId: '901342845910',
  projectId: 'shopapp-cf253', authDomain: 'shopapp-cf253.firebaseapp.com'});
firebase.messaging().onBackgroundMessage(payload => {
  // Legacy notification payloads are already displayed by FCM.
  if (payload.notification) return;
  return self.registration.showNotification(payload.data?.title || self.APP_BRANDING_NAME, notificationOptions(payload.data || {}));
});
