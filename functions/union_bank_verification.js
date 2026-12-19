'use strict';
/**
 * Monomart manual Union Bank ₹1 verification.
 * No automatic bank transfer is initiated by this module.
 * All settlements are restricted to the exact verificationBatches/{batchId} membership.
 */
const functions = require('firebase-functions');
const admin = require('firebase-admin');
const crypto = require('crypto');
const {encrypt, decrypt, fingerprint, maskAccount} = require('./payments/security/accountSecurity');
const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;
const LIMIT = 100; // 3 Firestore writes per record per batch, below 500.
const DEFAULT_COLUMNS = [
  {key: 'name', header: 'BeneficiaryName'},
  {key: 'account', header: 'BeneficiaryAccountNo'},
  {key: 'ifsc', header: 'BeneficiaryBankIFSCCode'},
  {key: 'amount', header: 'PaymentAmount'},
  {key: 'reference', header: 'Remarks'},
];
const KEYS = ['name', 'account', 'ifsc', 'amount', 'reference'];
const good = new Set(['SUCCESS', 'SUCCESSFUL', 'PAID', 'COMPLETED', 'CREDITED']);
const bad = new Set(['FAILED', 'FAILURE', 'UNSUCCESSFUL', 'REJECTED', 'RETURNED', 'REVERSED', 'CANCELLED', 'CANCELED', 'UNVERIFIED', 'NOT_VERIFIED']);
function requireAdmin(ctx) {
  if (!ctx.auth || ctx.auth.token.admin !== true) {
    throw new functions.https.HttpsError('permission-denied', 'Admin required.');
  }
  return ctx.auth.uid;
}
function requireAuth(ctx) {
  if (!ctx.auth) throw new functions.https.HttpsError('unauthenticated', 'Login required.');
  return ctx.auth.uid;
}
function fail(message, code = 'failed-precondition') {
  throw new functions.https.HttpsError(code, message);
}
function ts() { return FieldValue.serverTimestamp(); }
function csvField(value) {
  const str = String(value == null ? '' : value);
  return /[",\n\r]/.test(str) ? `"${str.replace(/"/g, '""')}"` : str;
}
function csvText(rows) { return '\uFEFF' + rows.map((row) => row.map(csvField).join(',')).join('\r\n') + '\r\n'; }
function normalize(value) { return String(value == null ? '' : value).trim().toLowerCase().replace(/[^a-z0-9]/g, ''); }
function normalizeAccount(value) { return String(value || '').replace(/\s/g, ''); }
function normalizeIfsc(value) { return String(value || '').trim().toUpperCase(); }
function cleanName(value) { return String(value || '').trim().replace(/[\x00-\x1f,]+/g, ' ').slice(0, 80); }
function digest(value) { return crypto.createHash('sha256').update(value).digest('hex'); }
function decodeCsv(source) {
  const input = String(source || '').replace(/^\uFEFF/, '');
  if (input.length > 400000) fail('Import file exceeds 400 KB.', 'invalid-argument');
  const records = []; let row = [], cell = '', quoted = false;
  for (let i = 0; i < input.length; i++) {
    const c = input[i];
    if (c === '"') {
      if (quoted && input[i + 1] === '"') { cell += '"'; i++; } else quoted = !quoted;
    } else if (c === ',' && !quoted) { row.push(cell.trim()); cell = ''; }
    else if ((c === '\r' || c === '\n') && !quoted) {
      if (c === '\r' && input[i + 1] === '\n') i++;
      row.push(cell.trim()); cell = '';
      if (row.some((x) => x)) records.push(row);
      row = [];
    } else cell += c;
  }
  if (quoted) fail('Malformed CSV: unclosed quotation mark.', 'invalid-argument');
  row.push(cell.trim());
  if (row.some((x) => x)) records.push(row);
  if (records.length > 2001) fail('Import file has too many rows.', 'invalid-argument');
  return records;
}
function templateFromSettings(settings) {
  const template = settings.unionVerificationCsvTemplate || {};
  const cols = template.columns || DEFAULT_COLUMNS;
  if (!Array.isArray(cols) || cols.length < 5 || cols.length > 16 ||
      cols.some((c) => !KEYS.includes(c.key) || typeof c.header !== 'string' || !/^[A-Za-z][A-Za-z0-9_ ]{0,79}$/.test(c.header)) ||
      KEYS.some((key) => cols.filter((c) => c.key === key).length !== 1)) {
    fail('Invalid unionVerificationCsvTemplate: all five supported keys must appear exactly once.');
  }
  return {id: String(template.id || 'union_ebiz'), version: String(template.version || '1'), columns: cols};
}
function renderRow(entry, account, cols) {
  const values = {name: entry.accountHolderName, account, ifsc: entry.ifsc, amount: '1.00', reference: entry.reference};
  return cols.map((col) => values[col.key]);
}
function providerStatus(data) { return String(data.verificationStatus || '').trim(); }

// Called from savePayoutMethod when walletSettings/default.verificationProvider == 'union_bank_manual'.
exports.queuePayoutMethod = async (data, ctx) => {
  const uid = requireAuth(ctx);
  const account = normalizeAccount(data.accountNumber);
  const ifsc = normalizeIfsc(data.ifsc || data.ifscCode);
  const name = cleanName(data.accountHolderName);
  if (!/^\d{6,24}$/.test(account) || !/^[A-Z]{4}0[A-Z0-9]{6}$/.test(ifsc) || name.length < 2 || /^[=+@-]/.test(name)) {
    fail('Valid bank account number, IFSC, and holder name required.', 'invalid-argument');
  }
  const settingsSnap = await db.collection('walletSettings').doc('default').get();
  const settings = settingsSnap.data() || {};
  if (!require('./union_policy').configured(settings)) fail('Check Union Bank settings.');
  const max = Number(settings.maxActiveBeneficiaries || 4);
  const id = fingerprint('bank', account, ifsc);
  const methods = db.collection('users').doc(uid).collection('payoutMethods');
  // Legacy verified beneficiaries may have random document IDs. Locate by
  // fingerprint first so changing providers does not duplicate a bank account.
  const [duplicate, active] = await Promise.all([
    methods.where('fingerprint', '==', id).limit(1).get(),
    methods.where('active', '==', true).get(),
  ]);
  const methodRef = duplicate.empty ? methods.doc(id) : duplicate.docs[0].ref;
  const prior = duplicate.empty ? await methodRef.get() : duplicate.docs[0];
  if (prior.exists && prior.data().active === true && prior.data().verified === true) {
    return {success: true, methodId: methodRef.id, beneficiaryId: methodRef.id, alreadyVerified: true,
      verified: true, accountHolderName: prior.data().accountHolderName, verificationFeeCharged: 0};
  }
  if (prior.exists && ['pending', 'in_batch'].includes(providerStatus(prior.data()))) {
    return {success: true, methodId: methodRef.id, beneficiaryId: methodRef.id, alreadyVerified: false, verified: false,
      verificationStatus: providerStatus(prior.data()), accountHolderName: prior.data().accountHolderName,
      verificationFeeCharged: 0};
  }
  if ((!prior.exists || prior.data().active !== true) && active.size >= max) {
    fail(`Maximum ${max} active beneficiaries allowed.`);
  }
  await db.runTransaction(async (tx) => {
    const fresh = await tx.get(methodRef);
    if (fresh.exists && fresh.data().verified === true) return;
    if (fresh.exists && fresh.data().verificationStatus === 'in_batch') {
      fail('This account is already in a bank verification file.');
    }
    tx.set(methodRef, {
      type: 'bank', active: true, verified: false,
      isDefault: fresh.exists ? fresh.data().isDefault === true : active.empty,
      fingerprint: id, provider: 'union_bank_manual_1rs',
      verificationStatus: 'pending', verificationBatchId: null, verificationReference: null,
      verificationFailureReason: null, verificationUtr: null,
      accountHolderName: name, ifsc, accountNumberEncrypted: encrypt(account),
      accountNumberMasked: maskAccount(account),
      bankName: String(data.bankName || '').slice(0, 100) || null,
      branchName: String(data.branchName || '').slice(0, 80) || null,
      verificationCharge: 0, verifiedAt: null,
      createdAt: fresh.exists ? fresh.data().createdAt || ts() : ts(), updatedAt: ts(),
    }, {merge: true});
  });
  return {success: true, methodId: methodRef.id, beneficiaryId: methodRef.id, alreadyVerified: false,
    verified: false, verificationStatus: 'pending', accountHolderName: name,
    accountNumberMasked: maskAccount(account), ifsc, provider: 'union_bank_manual_1rs', verificationFeeCharged: 0};
};

exports.adminGenerateUnionVerificationBatch = functions.runWith({timeoutSeconds: 180, memory: '512MB'}).https.onCall(async (data, ctx) => {
  const adminUid = requireAdmin(ctx);
  const settingsSnap = await db.collection('walletSettings').doc('default').get();
  const profile = templateFromSettings(settingsSnap.data() || {});
  const cap = Math.min(Math.max(Number(data.limit || LIMIT), 1), LIMIT);
  const snapshot = await db.collectionGroup('payoutMethods')
    .where('verificationStatus', '==', 'pending').limit(cap).get();
  if (snapshot.empty) return {success: false, message: 'No pending bank accounts.'};
  const id = `UVB-${Date.now()}-${String(crypto.randomInt(0, 100000)).padStart(5, '0')}`;
  const batchRef = db.collection('verificationBatches').doc(id);
  const entries = []; const invalid = [];
  for (const methodDoc of snapshot.docs) {
    const method = methodDoc.data();
    if (method.verified || method.active !== true || method.type !== 'bank') continue;
    try {
      const account = decrypt(method.accountNumberEncrypted);
      if (!/^\d{6,24}$/.test(account) || !/^[A-Z]{4}0[A-Z0-9]{6}$/.test(method.ifsc || '')) throw Error('Invalid account/IFSC');
      const uid = methodDoc.ref.parent.parent.id;
      const rowNo = entries.length + 1;
      entries.push({methodRef: methodDoc.ref, uid, methodId: methodDoc.id,
        rowNo, account, encryptedSnapshot: method.accountNumberEncrypted, accountLast5: account.slice(-5),
        accountHolderName: cleanName(method.accountHolderName), ifsc: method.ifsc,
        accountNumberMasked: maskAccount(account), fingerprint: method.fingerprint,
        reference: `${id}-${String(rowNo).padStart(3, '0')}`});
    } catch (err) { invalid.push({methodId: methodDoc.id, reason: err.message}); }
  }
  if (!entries.length) return {success: false, message: 'All queued bank accounts failed export validation.', invalid};
  const csv = csvText([profile.columns.map((c) => c.header), ...entries.map((e) => renderRow(e, e.account, profile.columns))]);
  await db.runTransaction(async (tx) => {
    const current = await Promise.all(entries.map((e) => tx.get(e.methodRef)));
    current.forEach((snap, i) => {
      if (!snap.exists || snap.data().verificationStatus !== 'pending' || snap.data().verified === true ||
          snap.data().fingerprint !== entries[i].fingerprint) {
        fail('A pending account changed while the batch was created. Retry.');
      }
    });
    tx.create(batchRef, {
      bank: 'union_bank_of_india', kind: 'bank_verification_1rs', status: 'exported',
      fileName: `${id}.csv`, lookupSuffix: id.slice(-5),
      count: entries.length, totalAmount: entries.length,
      template: profile, csvSha256: digest(csv),
      generatedAt: ts(), generatedBy: adminUid,
      verifiedCount: 0, unverifiedCount: 0, pendingCount: entries.length,
    });
    entries.forEach((e) => {
      tx.create(batchRef.collection('entries').doc(e.reference), {
        reference: e.reference, rowNo: e.rowNo, userUid: e.uid, methodId: e.methodId,
        accountLast5: e.accountLast5, accountHolderName: e.accountHolderName,
        accountNumberMasked: e.accountNumberMasked, accountNumberEncrypted: e.encryptedSnapshot, ifsc: e.ifsc,
        fingerprint: e.fingerprint, status: 'pending', verifiedAt: null,
      });
      // Account-suffix -> batch search index. Last five digits locate
      // candidates only, never authorize or reconcile any transaction.
      tx.create(db.collection('verificationAccountLookup').doc(e.reference), {
        accountLast5: e.accountLast5, batchId: id,
        reference: e.reference, accountHolderName: e.accountHolderName,
        accountNumberMasked: e.accountNumberMasked, ifsc: e.ifsc,
        generatedAt: ts(),
      });
      tx.update(e.methodRef, {
        verificationStatus: 'in_batch', verificationBatchId: id,
        verificationReference: e.reference, updatedAt: ts(),
      });
    });
  });
  return {success: true, batchId: id, fileName: `${id}.csv`, lookupSuffix: id.slice(-5),
    csv, count: entries.length, totalAmount: entries.length, invalidSkipped: invalid};
});

exports.adminListUnionVerificationBatches = functions.https.onCall(async (data, ctx) => {
  requireAdmin(ctx);
  const suffix = String(data?.lastFive || '').trim();
  let query = db.collection('verificationBatches');
  if (suffix) {
    if (!/^\d{5}$/.test(suffix)) fail('Enter exactly 5 digits.', 'invalid-argument');
    query = query.where('lookupSuffix', '==', suffix);
  } else query = query.orderBy('generatedAt', 'desc').limit(100);
  const snapshot = await query.get();
  return {batches: snapshot.docs.map((doc) => ({id: doc.id, ...doc.data(),
    generatedAtMillis: doc.data().generatedAt?.toMillis?.() || null,
    generatedAt: undefined}))};
});

exports.adminGetUnionVerificationBatch = functions.https.onCall(async (data, ctx) => {
  requireAdmin(ctx);
  const batchId = String(data?.batchId || '');
  const doc = await db.collection('verificationBatches').doc(batchId).get();
  if (!doc.exists) fail('Verification batch not found.', 'not-found');
  const entries = await doc.ref.collection('entries').orderBy('rowNo').get();
  return {batch: {id: doc.id, ...doc.data(), generatedAt: null},
    entries: entries.docs.map((item) => {
      const {accountNumberEncrypted: _secret, ...safe} = item.data();
      return {...safe, id: item.id, verifiedAt: null, updatedAt: null};
    })};
});

const refAliases = ['remarks', 'reference', 'clientreference', 'transactionreference', 'verificationid'];
const statusAliases = ['status', 'paymentstatus', 'transactionstatus', 'bankstatus'];
function column(headers, aliases) { return headers.findIndex((h) => aliases.includes(h)); }
function importRows(csv, profile) {
  const rows = decodeCsv(csv);
  if (rows.length < 2) fail('Bank result CSV must include a header and at least one row.', 'invalid-argument');
  const h = rows[0].map(normalize);
  const extraHeaders = Object.fromEntries((profile?.columns || []).map((c) => [c.key, normalize(c.header)]));
  const ref = column(h, [...refAliases, extraHeaders.reference].filter(Boolean)), status = column(h, statusAliases);
  const acct = column(h, ['beneficiaryaccountno', 'beneficiaryaccountnumber', 'accountnumber', 'accountno', extraHeaders.account].filter(Boolean));
  const ifsc = column(h, ['beneficiarybankifsccode', 'ifsccode', 'ifsc', extraHeaders.ifsc].filter(Boolean));
  const amount = column(h, ['paymentamount', 'amount', 'transactionamount', extraHeaders.amount].filter(Boolean));
  const utr = column(h, ['utr', 'utrnumber', 'bankreference', 'bankutr']);
  const reason = column(h, ['reason', 'failurereason', 'responsemessage']);
  if (ref < 0 && (acct < 0 || ifsc < 0)) {
    fail('Result CSV needs Remarks/reference or full Account Number + IFSC.', 'invalid-argument');
  }
  return {hasStatus: status >= 0, values: rows.slice(1).map((r) => ({
    reference: ref < 0 ? '' : String(r[ref] || '').trim(),
    status: status < 0 ? '' : String(r[status] || '').trim().toUpperCase(),
    account: acct < 0 ? '' : normalizeAccount(r[acct]),
    ifsc: ifsc < 0 ? '' : normalizeIfsc(r[ifsc]),
    amount: amount < 0 ? '' : String(r[amount] || '').trim(),
    utr: utr < 0 ? '' : String(r[utr] || '').trim().slice(0, 120),
    reason: reason < 0 ? '' : String(r[reason] || '').trim().slice(0, 250),
  }))};
}
function appendNotice(tx, userUid, ref, verified, reason) {
  const title = verified ? 'Bank ₹1 transfer verified' : 'Bank verification unsuccessful';
  tx.set(db.collection('users').doc(userUid).collection('notifications').doc(`union_verify_${ref}`), {
    type: 'payout_bank_verification', title,
    message: verified ? 'Your bank account received the ₹1 verification transfer. You may now use it for withdrawals.' :
      `Bank verification was not completed. ${reason || 'Please review your bank details.'}`,
    isRead: false, createdAt: ts(),
  }, {merge: true});
}

exports.adminReconcileUnionVerificationBatch = functions.runWith({timeoutSeconds: 540, memory: '512MB'}).https.onCall(async (data, ctx) => {
  const adminUid = requireAdmin(ctx);
  const batchId = String(data?.batchId || '').trim();
  if (!batchId) fail('Select the exact verification batch.', 'invalid-argument');
  const batchRef = db.collection('verificationBatches').doc(batchId);
  const batchDoc = await batchRef.get();
  if (!batchDoc.exists) fail('Verification batch not found.', 'not-found');
  const entriesSnap = await batchRef.collection('entries').get();
  const entries = entriesSnap.docs.map((x) => ({ref: x.ref, ...x.data()}));
  const byRef = new Map(entries.map((entry) => [entry.reference, entry]));
  const manual = Array.isArray(data.manualFailures) ? data.manualFailures : [];
  if (manual.length > LIMIT) fail('Too many manual failures.', 'invalid-argument');
  const successOnly = data.successOnly === true;
  const finalReport = data.finalReport === true;
  const confirmed = data.confirmed === true;
  const csv = String(data.csvText || '');
  if (!csv.trim() && !manual.length) fail('Upload the bank report or add manual failures.', 'invalid-argument');
  if (!confirmed) fail('Admin confirmation of the bank evidence is required.');
  if (csv.trim() && digest(csv) === batchDoc.data().csvSha256) {
    fail('This appears to be the original exported CSV, not proof of a bank transfer. Upload the actual bank result.');
  }
  const parsed = csv.trim() ? importRows(csv, batchDoc.data().template) : {hasStatus: true, values: []};
  if (!parsed.hasStatus && !successOnly) {
    fail('CSV has no status column. Check "Success-only report" only when the bank confirms every row was paid.');
  }
  if (!parsed.hasStatus && !csv.trim()) fail('Upload a bank report first.');
  if (finalReport && !successOnly && !parsed.hasStatus) fail('Final report requires explicit status or certified success-only file.');
  const results = new Map(); const unmatched = [];
  for (const record of parsed.values) {
    let entry = record.reference ? byRef.get(record.reference) : null;
    if (!entry && !record.reference && record.account && record.ifsc) {
      const candidates = [];
      for (const e of entries) {
        if (e.ifsc !== record.ifsc) continue;
        if (e.accountNumberEncrypted &&
            decrypt(e.accountNumberEncrypted) === record.account) candidates.push(e);
      }
      if (candidates.length === 1) entry = candidates[0];
    }
    if (!entry) { unmatched.push(record.reference || `account ***${record.account.slice(-5)}`); continue; }
    if (record.account || record.ifsc) {
      if (!entry.accountNumberEncrypted ||
          (record.account && decrypt(entry.accountNumberEncrypted) !== record.account) ||
          (record.ifsc && entry.ifsc !== record.ifsc)) {
        unmatched.push(`Mismatch: ${record.reference || entry.reference}`); continue;
      }
    }
    const state = parsed.hasStatus ? (good.has(record.status) ? 'verified' : bad.has(record.status) ? 'not_verified' : 'pending') : 'verified';
    // A failed transfer may show zero credited, but a successful verification
    // MUST correspond to an actual ₹1 payment, never ₹0 or another amount.
    if (record.amount) {
      const transferred = Number(record.amount);
      if (!Number.isFinite(transferred) || (state === 'verified' && transferred !== 1) ||
          (state !== 'verified' && transferred !== 0 && transferred !== 1)) {
        unmatched.push(`Amount mismatch: ${entry.reference}`); continue;
      }
    }
    if (results.has(entry.reference) && results.get(entry.reference).state !== state) {
      fail(`Contradictory bank results for ${entry.reference}.`);
    }
    results.set(entry.reference, {state, reason: record.reason, utr: record.utr, origin: 'bank_report'});
  }
  // Do not import a mixture of records from separate files: all bank
  // references must resolve to the currently selected verification batch.
  if (unmatched.length) {
    fail(`Wrong or malformed bank reply for ${batchId}: ${unmatched.length} unmatched row(s): ` +
      unmatched.slice(0, 5).join(', '));
  }
  for (const item of manual) {
    const ref = String(item.reference || '').trim(), reason = String(item.reason || '').trim().slice(0, 250);
    if (!byRef.has(ref)) fail(`Manual failure ${ref} does not belong to ${batchId}.`);
    if (reason.length < 3) fail(`Provide a reason for ${ref}.`, 'invalid-argument');
    if (results.get(ref)?.state === 'verified') fail(`Cannot mark bank-confirmed success ${ref} as failed.`);
    results.set(ref, {state: 'not_verified', reason, utr: '', origin: 'manual_admin'});
  }
  if (finalReport && !parsed.hasStatus && !successOnly) fail('Final results must be confirmed as a success-only report.');
  if (finalReport) {
    if (unmatched.length) fail('Cannot finalize: unmatched/invalid bank rows. Fix the report or import without finalization.');
    if (successOnly) entries.forEach((entry) => {
      if (!results.has(entry.reference)) results.set(entry.reference, {
        state: 'not_verified', reason: 'Absent from admin-certified final successful transfer report.',
        utr: '', origin: 'final_report_missing',
      });
    });
  }
  // Apply ALL statuses, method flags, notifications, batch counters and the
  // import audit in one Firestore transaction. Either this file is reconciled
  // consistently, or no account is changed. 100 entries <= 302 writes.
  const importId = `IMP-${Date.now()}-${crypto.randomBytes(3).toString('hex')}`;
  const auditRef = batchRef.collection('imports').doc(importId);
  const outcome = await db.runTransaction(async (tx) => {
    const currentBatch = await tx.get(batchRef);
    if (!currentBatch.exists) fail('Verification batch disappeared.');
    const entryDocs = await Promise.all(entries.map((e) => tx.get(e.ref)));
    const changedEntries = entries.filter((e) => {
      const result = results.get(e.reference);
      return result && result.state !== 'pending';
    });
    const methodRefs = changedEntries.map((entry) => db.collection('users')
      .doc(entry.userUid).collection('payoutMethods').doc(entry.methodId));
    const methodDocs = await Promise.all(methodRefs.map((ref) => tx.get(ref)));

    let verified = 0, unverified = 0, unchanged = 0;
    const counts = {verified: 0, not_verified: 0, pending: 0};
    const byEntryId = new Map(entries.map((entry, index) => [entry.reference, entryDocs[index]]));
    const byMethodId = new Map(changedEntries.map((entry, index) => [entry.reference,
      {ref: methodRefs[index], doc: methodDocs[index]}]));

    for (const entry of entries) {
      const current = byEntryId.get(entry.reference);
      if (!current?.exists) fail(`Missing verification entry ${entry.reference}.`);
      const previous = String(current.data().status || 'pending');
      const result = results.get(entry.reference);
      let nextState = previous;
      if (result && result.state !== 'pending') {
        const item = byMethodId.get(entry.reference);
        if (previous === result.state) {
          unchanged++;
        } else {
          if (!['pending', 'in_batch'].includes(previous)) {
            fail(`Cannot change finalized ${entry.reference} from ${previous} to ${result.state}.`);
          }
          if (!item.doc.exists) fail(`Payout account missing for ${entry.reference}.`);
          const method = item.doc.data();
          if (method.verificationBatchId !== batchId ||
              method.verificationReference !== entry.reference ||
              method.fingerprint !== entry.fingerprint) {
            fail(`Wrong file or bank account membership for ${entry.reference}.`);
          }
          const valid = result.state === 'verified';
          tx.update(entry.ref, {
            status: result.state, failureReason: valid ? null : result.reason,
            utr: result.utr || null, decisionOrigin: result.origin,
            updatedAt: ts(), decidedBy: adminUid,
          });
          tx.update(item.ref, {
            verified: valid, verificationStatus: valid ? 'bank_transfer_verified' : 'not_verified',
            verificationFailureReason: valid ? null : result.reason,
            verificationUtr: result.utr || null, verifiedAt: valid ? ts() : null,
            updatedAt: ts(),
          });
          appendNotice(tx, entry.userUid, entry.reference, valid, result.reason);
          if (valid) verified++; else unverified++;
          nextState = result.state;
        }
      }
      counts[nextState] = (counts[nextState] || 0) + 1;
    }

    tx.create(auditRef, {
      sourceSha256: csv.trim() ? digest(csv) : null, rowCount: parsed.values.length,
      unmatched,
      manualFailures: manual.map((m) => ({
        reference: String(m.reference || '').slice(0, 120),
        reason: String(m.reason || '').slice(0, 250),
      })),
      successOnly, finalReport, verified, unverified, unchanged,
      importedBy: adminUid, importedAt: ts(),
    });
    tx.set(batchRef, {
      verifiedCount: counts.verified, unverifiedCount: counts.not_verified,
      pendingCount: counts.pending, lastImportId: importId, updatedAt: ts(),
      status: counts.pending === 0 ? 'reconciled' : 'partially_reconciled',
    }, {merge: true});
    return {verified, unverified, unchanged, pending: counts.pending};
  });
  return {success: true, batchId, ...outcome, unmatched, importId};
});

exports.adminGetUnionVerificationTemplate = functions.https.onCall(async (_, ctx) => {
  requireAdmin(ctx);
  const snap = await db.collection('walletSettings').doc('default').get();
  return {template: templateFromSettings(snap.data() || {})};
});
exports.adminSetUnionVerificationTemplate = functions.https.onCall(async (data, ctx) => {
  const uid = requireAdmin(ctx);
  const input = data?.template || {};
  const requested = {unionVerificationCsvTemplate: {
    id: String(input.id || 'union_ebiz').slice(0, 60),
    version: String(input.version || '').slice(0, 30),
    columns: input.columns,
  }};
  if (!requested.unionVerificationCsvTemplate.version) fail('A template version is required.', 'invalid-argument');
  const profile = templateFromSettings(requested);
  const settingsRef = db.collection('walletSettings').doc('default');
  await settingsRef.set({unionVerificationCsvTemplate: profile}, {merge: true});
  await db.collection('verificationTemplateChanges').add({template: profile, changedBy: uid, changedAt: ts()});
  return {success: true, template: profile};
});

exports.adminDownloadUnionVerificationBatch = functions.https.onCall(async (data, ctx) => {
  requireAdmin(ctx);
  const batchId = String(data?.batchId || '').trim();
  const batchRef = db.collection('verificationBatches').doc(batchId);
  const batch = await batchRef.get();
  if (!batch.exists) fail('Verification file not found.', 'not-found');
  const profile = batch.data().template;
  if (!profile || !Array.isArray(profile.columns)) fail('Saved template missing.');
  const docs = await batchRef.collection('entries').orderBy('rowNo').get();
  const rows = [profile.columns.map((c) => c.header)];
  for (const doc of docs.docs) {
    const e = doc.data();
    if (!e.accountNumberEncrypted) fail(`Encrypted snapshot missing for ${e.reference}.`);
    rows.push(renderRow(e, decrypt(e.accountNumberEncrypted), profile.columns));
  }
  const csv = csvText(rows);
  if (digest(csv) !== batch.data().csvSha256) {
    fail('Export checksum differs from original file. Manual investigation required.');
  }
  return {success: true, batchId, csv, fileName: batch.data().fileName,
    sha256: batch.data().csvSha256};
});

// Existing Flutter UI expects these management callables. Keep account
// ownership server-side and block deletion while a file is unsettled.
exports.deletePayoutMethod = functions.https.onCall(async (data, ctx) => {
  const uid = requireAuth(ctx);
  const methodId = String(data?.methodId || data?.savedMethodId || '').trim();
  if (!methodId) fail('Method ID required.', 'invalid-argument');
  const ref = db.collection('users').doc(uid).collection('payoutMethods').doc(methodId);
  await db.runTransaction(async (tx) => {
    const doc = await tx.get(ref);
    if (!doc.exists) fail('Beneficiary not found.', 'not-found');
    if (doc.data().verificationStatus === 'in_batch') {
      fail('Cannot remove an account currently in a bank verification file.');
    }
    tx.update(ref, {active: false, isDefault: false, updatedAt: ts()});
  });
  return {success: true};
});
exports.setDefaultPayoutMethod = functions.https.onCall(async (data, ctx) => {
  const uid = requireAuth(ctx);
  const methodId = String(data?.methodId || data?.savedMethodId || '').trim();
  if (!methodId) fail('Method ID required.', 'invalid-argument');
  const methods = db.collection('users').doc(uid).collection('payoutMethods');
  const active = await methods.where('active', '==', true).get();
  if (!active.docs.some((doc) => doc.id === methodId)) fail('Active beneficiary not found.', 'not-found');
  const batch = db.batch();
  active.docs.forEach((doc) => batch.update(doc.ref, {
    isDefault: doc.id === methodId, updatedAt: ts(),
  }));
  await batch.commit();
  return {success: true};
});


exports.adminFindUnionVerificationFilesByAccountSuffix = functions.https.onCall(async (data, ctx) => {
  requireAdmin(ctx);
  const lastFive = String(data?.lastFive || '').trim();
  if (!/^\d{5}$/.test(lastFive)) fail('Enter exactly the last five account digits.', 'invalid-argument');
  const snap = await db.collection('verificationAccountLookup')
    .where('accountLast5', '==', lastFive).limit(100).get();
  return {matches: snap.docs.map((doc) => ({
    batchId: doc.data().batchId, reference: doc.data().reference,
    accountHolderName: doc.data().accountHolderName,
    accountNumberMasked: doc.data().accountNumberMasked,
    ifsc: doc.data().ifsc,
  }))};
});
