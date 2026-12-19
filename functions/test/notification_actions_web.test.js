"use strict";
const assert = require('node:assert/strict');
const test = require('node:test');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
function loadWorker() {
  let click; let background;
  const events = []; const shown = []; const opened = [];
  let closed = 0;
  const source = fs.readFileSync(path.join(__dirname, '../../web/firebase-messaging-sw.js'), 'utf8');
  vm.runInNewContext(source, {
    URL, Date, Math, importScripts() {},
    self: {location: {href: 'https://example.com/app/firebase-messaging-sw.js'},
      registration: {scope: 'https://example.com/app/firebase-cloud-messaging-push-scope',
        showNotification: async (title, options) => shown.push({title, options})},
      addEventListener: (_, fn) => { click = fn; }},
    clients: {matchAll: async () => [], openWindow: async url => opened.push(url)},
    firebase: {initializeApp() {}, messaging: () => ({onBackgroundMessage: fn => { background = fn; }})},
    notificationOptions: data => ({data}),
    notificationStore: async (_, fn) => fn({put: e => events.push(e)}),
  });
  return {events, shown, opened, get closed() { return closed; }, background,
    async click(action) {
      let finished;
      click({action, stopImmediatePropagation() {}, waitUntil: p => { finished = p; },
        notification: {data: {notificationId: 'n1', userUid: 'u1', buttons: JSON.stringify([
          {id: 'button_0', label: 'Check', action: 'open_page', route: 'orders'},
          {id: 'button_1', label: 'Remind Me Later', action: 'remind_later'},
        ])}, close: () => { closed++; }}});
      await finished;
    }};
}
test('web reminder closes the notification, persists the click and does not open a window', async () => {
  const worker = loadWorker(); await worker.click('button_1');
  assert.equal(worker.closed, 1); assert.equal(worker.events.length, 1);
  assert.equal(worker.events[0].actionId, 'button_1');
  assert.ok(worker.events[0].data.actionClickedAt > 0);
  assert.equal(worker.opened.length, 0);
});
test('web open and body clicks preserve routing and open the actual app base', async () => {
  for (const action of ['', 'button_0']) {
    const worker = loadWorker(); await worker.click(action);
    assert.equal(worker.opened[0], 'https://example.com/app/');
    assert.equal(worker.events[0].actionId, action);
  }
});
test('web data push is rendered once by the worker', async () => {
  const worker = loadWorker();
  await worker.background({data: {title: 'Hello', notificationId: 'n1'}});
  assert.equal(worker.shown.length, 1); assert.equal(worker.shown[0].title, 'Hello');
});
