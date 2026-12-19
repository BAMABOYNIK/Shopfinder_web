'use strict';
const crypto=require('node:crypto');
const valid=/^[\w-]{1,128}$/;
exports.options=process.env.MEDIA_UPLOAD_ORIGIN?{secrets:['MEDIA_SECRET']}:{};
exports.origin=()=>{
  const value=process.env.MEDIA_UPLOAD_ORIGIN||'';
  if(!/^https:\/\/[a-z0-9.-]+$/.test(value)||!(process.env.MEDIA_SECRET?.length>=32))throw Error('Media service is disabled');
  return value;
};
exports.ticket=(path,method='PUT')=>{
  const origin=exports.origin();
  const exp=Date.now()+600000;
  const sig=crypto.createHmac('sha256',process.env.MEDIA_SECRET).update([method,path,exp].join('\n')).digest('hex');
  return {uploadUrl:origin+'/'+path+'?exp='+exp+'&sig='+sig,publicUrl:origin+'/'+path};
};
exports.image=async(db,functions,data,context)=>{
  const fail=code=>{throw new functions.https.HttpsError(code,'Public image upload denied.');};
  if(!context.auth)fail('unauthenticated');
  if(!context.app)fail('failed-precondition');
  const {shopId}=data||{};
  if(typeof shopId!=='string'||!valid.test(shopId))fail('invalid-argument');
  const ref=db.collection('shops').doc(shopId);
  const budget=ref.collection('_media').doc('budget');
  const hour=Math.floor(Date.now()/3600000);
  await db.runTransaction(async tx=>{
    const shop=(await tx.get(ref)).data();
    if(!shop||shop.ownerId!==context.auth.uid||shop.is_deleted===true)fail('permission-denied');
    const usage=(await tx.get(budget)).data();
    const used=usage?.hour===hour?usage.used:0;
    if(used>=Number(process.env.MEDIA_HOURLY_LIMIT||300))fail('resource-exhausted');
    tx.set(budget,{hour,used:used+1});
  });
  return exports.ticket('images/'+shopId+'/'+crypto.randomUUID());
};
exports.duration=async path=>{
  const res=await fetch(exports.origin()+'/'+path,{method:'HEAD',redirect:'error',signal:AbortSignal.timeout(15000)});
  if(!res.ok)throw Error('Missing video');
  return Number(res.headers.get('x-duration'));
};
exports.remove=async path=>{
  const res=await fetch(exports.ticket(path,'DELETE').uploadUrl,{method:'DELETE',redirect:'error',signal:AbortSignal.timeout(15000)});
  if(!res.ok)throw Error('Delete failed');
};
