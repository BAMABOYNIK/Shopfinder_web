// Same-origin durable inbox shared by the service worker and the page.
async function notificationDB() {
  return new Promise((resolve, reject) => {
    const request = indexedDB.open('shopfinder-notification-actions', 1);
    request.onupgradeneeded = () => request.result.createObjectStore('events', {keyPath: 'id'});
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
}
async function notificationStore(mode, operation) {
  const db = await notificationDB();
  return new Promise((resolve, reject) => {
    const tx = db.transaction('events', mode);
    const result = operation(tx.objectStore('events'));
    tx.oncomplete = () => { db.close(); resolve(result.result); };
    tx.onerror = () => { db.close(); reject(tx.error); };
  });
}
function notificationOptions(data) {
  let buttons = [];
  try { buttons = JSON.parse(data.buttons || '[]'); } catch (_) {}
  return {body: data.body || '', data, tag: data.notificationId,
    actions: buttons.slice(0, 3).map(b => ({action: b.id, title: b.label}))};
}
