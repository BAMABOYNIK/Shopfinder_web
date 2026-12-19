/* Unit checks for CSV parsing/format; bank calls require a Firebase emulator. */
'use strict';
const assert = require('assert');
const fs = require('fs');
const vm = require('vm');
const path = require('path');
const source = fs.readFileSync(path.join(__dirname, '..', 'union_bank_verification.js'), 'utf8');
const firestore = () => ({});
firestore.FieldValue = {serverTimestamp: () => 'serverTimestamp'};
const fns = {https: {onCall: (fn) => fn}, runWith: () => ({https: {onCall: (fn) => fn}})};
const sandbox = {
  module: {exports: {}}, exports: {}, Buffer,
  require: (name) => name === 'firebase-functions' ? fns :
    name === 'firebase-admin' ? {firestore} :
    name === 'crypto' ? require('crypto') :
    name === './payments/security/accountSecurity' ? {decrypt: (v) => v, encrypt: (v) => v,
      fingerprint: () => 'test', maskAccount: (v) => v.slice(-4)} : require(name),
};
sandbox.exports = sandbox.module.exports;
vm.runInNewContext(source + '\nmodule.exports.pure = {decodeCsv, importRows, templateFromSettings, csvText, renderRow};', sandbox);
const {decodeCsv, importRows, templateFromSettings, csvText, renderRow} = sandbox.module.exports.pure;
const profile = templateFromSettings({});
assert.strictEqual(profile.columns.length, 5);
const sample = 'BeneficiaryName,BeneficiaryAccountNo,BeneficiaryBankIFSCCode,PaymentAmount,Remarks\r\n'
  + 'JOHN DOE,026291800001191,YESB0000262,130.00,WD-1785309968500-6530\r\n';
const parsed = importRows(sample, profile);
assert.strictEqual(parsed.hasStatus, false);
assert.strictEqual(parsed.values[0].account, '026291800001191'); // leading zero preserved
assert.strictEqual(parsed.values[0].amount, '130.00'); // uploaded example is payout, not ₹1
const status = importRows('Remarks,Status,UTR,FailureReason\r\nUVB-1-12345-001,SUCCESS,U123,\r\n', profile);
assert.strictEqual(status.hasStatus, true);
assert.strictEqual(status.values[0].utr, 'U123');
const changed = templateFromSettings({unionVerificationCsvTemplate: {
  id: 'bank_v2', version: '2', columns: [
    {key: 'reference', header: 'MyRef'}, {key: 'amount', header: 'AmountINR'},
    {key: 'ifsc', header: 'MyIFSC'}, {key: 'account', header: 'MyAccount'},
    {key: 'name', header: 'ReceiverName'},
  ],
}});
const output = csvText([changed.columns.map((c) => c.header), renderRow({
  reference: 'UVB-1-12345-001', accountHolderName: 'Test, User', ifsc: 'YESB0000262',
}, '026291800001191', changed.columns)]);
assert(output.includes('"Test, User"'));
const reparse = importRows(output, changed);
assert.strictEqual(reparse.values[0].reference, 'UVB-1-12345-001');
assert.strictEqual(reparse.values[0].account, '026291800001191');
assert.strictEqual(reparse.values[0].amount, '1.00');
assert.strictEqual(decodeCsv('"a, b",c\r\n')[0][0], 'a, b');
console.log('PASS: Union CSV standard/custom template, leading zeros, status and escaping.');
