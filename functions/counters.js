'use strict';
// Read the current aggregate in a transaction. Retries, duplicates and out-of-order
// events converge without a per-notification marker or a periodic scan.
exports.refresh=async(db,user)=>{
  const summary=user.collection('stats').doc('summary');
  return db.runTransaction(async tx=>{
    const old=await tx.get(summary);
    const count=(await tx.get(user.collection('notifications').where('isRead','==',false).count())).data().count;
    if(old.data()?.unreadCount!==count)tx.set(summary,{unreadCount:count},{merge:true});
    return count;
  });
};
exports.changed=change=>[change.before,change.after].map(s=>s.exists&&s.data().isRead===false).reduce((a,b)=>a!==b);
exports.followers=async(db,fn,data,ctx)=>{
  const id=data?.shopId;
  if(!ctx.auth||typeof id!=='string'||!id||id.includes('/'))throw new fn.https.HttpsError('permission-denied','Owner required.');
  const shop=db.collection('shops').doc(id), ref=shop.collection('_stats').doc('followers');
  const now=Date.now();
  return db.runTransaction(async tx=>{
    if((await tx.get(shop)).data()?.ownerId!==ctx.auth.uid)throw new fn.https.HttpsError('permission-denied','Owner required.');
    const previous=(await tx.get(ref)).data();
    if(previous?.asOf>now-900000)return previous;
    const count=(await tx.get(shop.collection('followers').count())).data().count;
    tx.set(ref,{count,asOf:now});
    return {count,asOf:now};
  });
};
