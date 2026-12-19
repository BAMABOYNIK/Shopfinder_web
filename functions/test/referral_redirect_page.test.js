'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const html = fs.readFileSync(path.resolve(__dirname, '../../public/index.html'), 'utf8');
const redirectCode = html.match(/<script>([\s\S]*?)<\/script>/)[1];
const playStore = require('../app_branding.json').playStoreUrl;

function redirect(pathname, search, userAgent = 'Mozilla/5.0 (Linux; Android 14)') {
  let navigatedTo = null;
  vm.runInNewContext(redirectCode, {
    URLSearchParams,
    navigator: {userAgent},
    window: {
      location: {
        pathname,
        search,
        replace: (url) => { navigatedTo = url; },
      },
    },
  });
  return navigatedTo;
}

test('registration links preserve referral codes in Play install referrer', () => {
  assert.equal(
    redirect('/register', '?ref_code=ab12cd34'),
    playStore + '&referrer=ref_code%3DAB12CD34',
  );
  assert.equal(
    redirect('/register', '?ref=ZX987654'),
    playStore + '&referrer=ref_code%3DZX987654',
  );
});

test('invalid, unrelated and non-referral visits do not carry a code', () => {
  assert.equal(redirect('/register', '?ref_code=bad'), playStore);
  assert.equal(redirect('/other', '?ref_code=AB12CD34'), playStore);
  assert.equal(redirect('/register', ''), playStore);
  assert.equal(redirect('/', ''), playStore);
});

test('iPhone visitors are sent to the full web app with referral preserved', () => {
  const iphone = 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)';
  assert.equal(redirect('/register', '?ref_code=ab12cd34', iphone),
    'https://monomart.web.app/register?ref_code=AB12CD34');
  assert.equal(redirect('/register', '?ref_code=bad', iphone),
    'https://monomart.web.app/register');
});

test('desktop and other-device visitors use web app, not Google Play', () => {
  assert.equal(redirect('/', '', 'Mozilla/5.0 (Macintosh; Intel Mac OS X)'),
    'https://monomart.web.app/');
  assert.equal(redirect('/other', '?ref_code=AB12CD34', 'Mozilla/5.0 (X11; Linux x86_64)'),
    'https://monomart.web.app/');
});
