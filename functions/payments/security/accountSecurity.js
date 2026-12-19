'use strict';

const crypto = require('crypto');
const functions = require('firebase-functions');

function encryptionKey() {
  const configured =
    process.env.ACCOUNT_ENCRYPTION_KEY ||
    functions.config().payout?.encryption_key ||
    '';

  if (!/^[a-fA-F0-9]{64}$/.test(configured)) {
    throw new functions.https.HttpsError(
      'failed-precondition',
      'ACCOUNT_ENCRYPTION_KEY must be configured as exactly 64 hexadecimal characters.',
    );
  }

  return Buffer.from(configured, 'hex');
}

function encrypt(value) {
  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', encryptionKey(), iv);
  const encrypted = Buffer.concat([
    cipher.update(String(value), 'utf8'),
    cipher.final(),
  ]);
  const tag = cipher.getAuthTag();

  return [
    'v1',
    iv.toString('base64'),
    tag.toString('base64'),
    encrypted.toString('base64'),
  ].join('.');
}

function decrypt(payload) {
  const [version, ivText, tagText, encryptedText] =
    String(payload || '').split('.');

  if (version !== 'v1' || !ivText || !tagText || !encryptedText) {
    throw new Error('Invalid encrypted payout value.');
  }

  const decipher = crypto.createDecipheriv(
    'aes-256-gcm',
    encryptionKey(),
    Buffer.from(ivText, 'base64'),
  );
  decipher.setAuthTag(Buffer.from(tagText, 'base64'));

  return Buffer.concat([
    decipher.update(Buffer.from(encryptedText, 'base64')),
    decipher.final(),
  ]).toString('utf8');
}

function fingerprint(type, primary, secondary = '') {
  return crypto
    .createHmac('sha256', encryptionKey())
    .update([
      String(type).trim().toLowerCase(),
      String(primary).trim().toLowerCase(),
      String(secondary).trim().toUpperCase(),
    ].join('|'))
    .digest('hex');
}

function maskAccount(accountNumber) {
  const value = String(accountNumber || '').replace(/\s+/g, '');
  return value ? `XXXXXX${value.slice(-4)}` : '';
}

function maskUpi(upiId) {
  const [name, handle] = String(upiId || '').split('@');
  if (!name || !handle) return '';
  const visible = name.length <= 2 ? name[0] || '' : name.slice(0, 2);
  return `${visible}${'*'.repeat(Math.max(2, name.length - visible.length))}@${handle}`;
}

module.exports = {
  decrypt,
  encrypt,
  fingerprint,
  maskAccount,
  maskUpi,
};
