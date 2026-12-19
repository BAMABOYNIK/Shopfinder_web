// One account or shop at a time. Dry run by default.
const admin=require('firebase-admin'), counters=require('../counters');
const [projectId,type,id,flag]=process.argv.slice(2);
if(!projectId||!['user','shop'].includes(type)||!id||id.includes('/')||(flag&&flag!=='--apply'))throw Error('PROJECT_ID user|shop ID [--apply]');
admin.initializeApp({projectId});
const db=admin.firestore();
async function run(){
  const ref=db.collection(type+'s').doc(id);
  const snap=await ref.get();
  if(!snap.exists)throw Error('No such account or shop');
  if(type==='user'){
    const unreadCount=flag?await counters.refresh(db,ref):(await ref.collection('notifications').where('isRead','==',false).count().get()).data().count;
    console.log({unreadCount});return;
  }
  const count=(await ref.collection('followers').count().get()).data().count;
  const query=db.collection('products').where('shopId','==',id).select('is_deleted','isDeleted');
  let productUsage=0;
  for await(const row of query.stream()){
    if(row.data().is_deleted!==true&&row.data().isDeleted!==true)productUsage++;
  }
  console.log({count,productUsage});
  if(flag){
    await ref.update({productUsage,productUsageRevision:snap.data().productQuotaRevision||0},{lastUpdateTime:snap.updateTime});
    await ref.collection('_stats').doc('followers').set({count,asOf:Date.now()});
  }
}
run().catch(e=>{console.error(e.message);process.exitCode=1;});
