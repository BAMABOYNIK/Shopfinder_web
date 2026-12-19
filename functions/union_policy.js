'use strict';
exports.configured=s=>s?.payoutProvider==='union_bank_bulk'&&s.verificationProvider==='union_bank_manual';
exports.validMethod=m=>m?.type==='bank'&&m.active===true&&m.verified===true;
exports.bank=r=>r.payoutProvider==='union_bank_bulk'&&r.paymentMethod==='bank'&&!r.bulkpeReferenceId&&!r.bulkpeTransactionId;
exports.exportable=r=>exports.bank(r)&&!r.payoutBatchId&&!r.bankFileGeneratedAt;
exports.review=r=>{
  if(r.payoutProvider==='bulkpe'||r.bulkpeReferenceId||r.bulkpeTransactionId)return true;
  if(['completed','rejected','failed','security_failed'].includes(r.status))return Number(r.lockedAmount||0)!==0;
  if(['pending','approved'].includes(r.status))return !exports.exportable(r);
  return !(['bank_file_generated','bank_processing'].includes(r.status)&&exports.bank(r)&&r.payoutBatchId);
};
exports.plan=(settings,existing)=>{
  if(!exports.configured(settings)) throw Error('Unexpected providers');
  const moved={};
  for(const k of ['bulkCorporateId','bulkDebitAccountNumber','bulkDebitIfsc']){
    if(!Object.hasOwn(settings,k))continue;
    if(Object.hasOwn(existing,k)&&existing[k]!==settings[k])throw Error('Private field conflict');
    moved[k]=settings[k];
  }
  return moved;
};
