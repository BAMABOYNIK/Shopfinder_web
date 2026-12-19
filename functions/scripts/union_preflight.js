const p=require('../union_policy');
const admin=require('firebase-admin');
async function run(){
  const [projectId,flag,...rest]=process.argv.slice(2);
  if(!/^[a-z][a-z0-9-]{4,29}$/.test(projectId||'')||rest.length||(flag&&flag!=='--move-bank-fields'))throw Error('Check arguments');
  admin.initializeApp({projectId});
  const db=admin.firestore(), source=db.doc('walletSettings/default'), dest=db.doc('privateSettings/bankConfig');
  const fields=Object.keys(p.plan((await source.get()).data(),{})).length;
  const q=db.collection('redeemRequests').orderBy(admin.firestore.FieldPath.documentId()).select('payoutProvider','paymentMethod','lockedAmount','status','bulkpeReferenceId','bulkpeTransactionId','payoutBatchId','bankFileGeneratedAt').limit(300);
  let cursor,scanned=0,review=0;
  for(;;){
    const page=await (cursor?q.startAfter(cursor):q).get();
    for(const doc of page.docs){scanned++;if(p.review(doc.data()))review++;}
    if(page.size<300)break;
    cursor=page.docs.at(-1);
  }
  console.log({projectId,scanned,review,fields});
  if(review){process.exitCode=2;return;}
  if(!flag)return;
  await db.runTransaction(async tx=>{
    const values=p.plan((await tx.get(source)).data(),(await tx.get(dest)).data()||{});
    if(!Object.keys(values).length)return;
    tx.set(dest,values,{merge:true});
    tx.update(source,Object.fromEntries(Object.keys(values).map(k=>[k,admin.firestore.FieldValue.delete()])));
  });
}
run().catch(()=>{console.error('Check project, credentials, providers and private field conflicts.');process.exitCode=1;});
