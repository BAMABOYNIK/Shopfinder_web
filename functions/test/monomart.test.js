'use strict';
const test=require('node:test'),assert=require('node:assert/strict'),vm=require('node:vm'),fs=require('node:fs');
const broadcast=require('../broadcast'),policy=require('../union_policy'),counts=require('../counters'),media=require('../media');
const ctx={auth:{uid:'seller',token:{admin:true}}};
const input={title:'Offer',message:'Shop update',shopId:'101'};
function harness({fail=false,limit=1}={}){
 const writes=[],pushes=[];
 const ref={id:'campaign',set:async value=>writes.push(value)};
 const shop={collection(name){assert.equal(name,'notificationCampaigns');return {doc:()=>ref};}};
 const tx={
   get:async target=>{assert.equal(target,shop);return {exists:true,data:()=>({
     ownerId:'seller',packageStatus:'active',categoryLimits:{notifications:limit}})};},
   create:(target,v)=>writes.push(v),update:(target,v)=>writes.push(v),set:(target,v)=>writes.push(v),commit:async()=>{},
 };
 const db={collection(name){
   assert.ok(['announcementFeed','adminNotificationCampaigns','shops'].includes(name),name);
   return {doc:()=>name==='shops'?shop:ref};},batch:()=>tx,runTransaction:async fn=>fn(tx)};
 const admin={initializeApp(){},firestore:Object.assign(()=>db,{FieldValue:{serverTimestamp:()=>1}}),
   messaging:()=>({send:async message=>{pushes.push(message);if(fail)throw Error('network');}})};
 class HttpsError extends Error{constructor(code,msg){super(msg);this.code=code;}}
 const functions={https:{onCall:f=>f,onRequest:f=>f,HttpsError},runWith:()=>functions,firestore:{document:()=>({onWrite:f=>f})}};
 const api={};
 for(const file of ['index','shop_follower_notifications']){
   vm.runInNewContext(fs.readFileSync(require.resolve('../'+file),'utf8'),{
     exports:api,process:{env:{SHOP_TOPIC_SEND:'true',ADMIN_TOPIC_SEND:'true'}},console,
     require(name){
       if(name==='firebase-admin')return admin;
       if(name==='firebase-functions')return functions;
       if(name==='./broadcast')return broadcast;
       if(name==='crypto')return require('node:crypto');
       if(name==='razorpay')return class {};
       return {};
     }
   });
 }
 return {api,writes,pushes};
}
for(const [audience,topic] of [['customer','monomart_customers'],['shopkeeper','monomart_shopkeepers'],['all','monomart_all']]){
 test('admin '+audience+' uses one topic and no user scans',async()=>{
   const {api,writes,pushes}=harness();
   const result=await api.sendAdminNotification({...input,audience},ctx);
   assert.equal(result.recipientCount,null);assert.equal(pushes.length,1);
   assert.equal(pushes[0].topic,topic);assert.equal(pushes[0].data.userUid,undefined);
   assert.equal(JSON.parse(pushes[0].data.buttons)[1].action,'remind_later');
   assert.equal(writes[1].createdBy,undefined);
 });
}
test('private recipients rejected in public helper',async()=>{
 await assert.rejects(broadcast.adminCampaign(null,null,'admin','selected',{}),/Private audience/);
});
test('one shop send reserves one allowance without scanning followers',async()=>{
 const {api,writes,pushes}=harness();
 const result=await api.sendShopFollowerNotification(input,ctx);
 assert.equal(result.used,1);assert.equal(result.remaining,0);
 assert.equal(pushes.length,1);assert.equal(pushes[0].topic,'shop_MTAx');
 assert.notEqual(pushes[0].topic,broadcast.shopTopic('102'));
 assert.equal(pushes[0].data.route,'shop_details');
 assert.equal(writes.filter(w=>w.notificationUsage===1).length,1);
 assert.equal(writes[0].ownerId,undefined);
});
test('ownership and package checks before posting',async()=>{
 for(const [auth,limit] of [[{auth:{uid:'other'}},1],[ctx,0]]){
   const {api,writes,pushes}=harness({limit});
   await assert.rejects(api.sendShopFollowerNotification(input,auth));
   assert.equal(writes.length+pushes.length,0);
 }
});
test('push failure leaves one shared item without duplicate fallback',async()=>{
 const {api,writes,pushes}=harness({fail:true});
 assert.equal((await api.sendShopFollowerNotification(input,ctx)).status,'push_failed');
 assert.equal(pushes.length,1);assert.equal(writes[0].topic,'shop_MTAx');
});
test('web subscription needs auth and public topics',async()=>{
 const f={https:{HttpsError:Error}};
 await assert.rejects(broadcast.web(null,f,{},{}),/unauthenticated/);
 await assert.rejects(broadcast.web(null,f,{token:'t',subscribe:true,topics:['private']},ctx),/invalid-argument/);
});
test('unread trigger ignores updates unrelated to reading',()=>{
 const doc=isRead=>({exists:true,data:()=>({isRead})});
 assert.equal(counts.changed({before:doc(false),after:doc(false)}),false);
 assert.equal(counts.changed({before:doc(false),after:doc(true)}),true);
 assert.equal(counts.changed({before:doc(false),after:{exists:false}}),true);
});
test('unread count converges on repeated triggers without duplicate writes',async()=>{
 let total=0,writes=0;
 const q={collection:()=>q,doc:()=>q,where:()=>q,count:()=>1};
 const db={runTransaction:fn=>fn({get:async r=>({data:()=>r===1?{count:5}:{unreadCount:total}}),set:(_,d)=>{total=d.unreadCount;writes++;}})};
 await counts.refresh(db,q);await counts.refresh(db,q);
 assert.equal(total,5);assert.equal(writes,1);
});
test('bank-only export and preflight',()=>{
 const r={paymentMethod:'bank',payoutProvider:'union_bank_bulk',status:'approved'};
 assert.ok(policy.exportable(r));assert.ok(!policy.review(r));
 for(const edit of [{payoutBatchId:'id'},{bulkpeReferenceId:'ref'},{paymentMethod:'upi'},{payoutProvider:'bulkpe'}]){
   assert.ok(!policy.exportable({...r,...edit}));assert.ok(policy.review({...r,...edit}));
 }
 assert.ok(policy.review({...r,status:'payout_uncertain'}));
});
test('private settings migration refuses conflicts and preserves fee',()=>{
 const s={verificationProvider:'union_bank_manual',payoutProvider:'union_bank_bulk',bulkCorporateId:'example',verificationFee:5};
 assert.deepEqual(policy.plan(s,{}),{bulkCorporateId:'example'});
 assert.throws(()=>policy.plan(s,{bulkCorporateId:'other'}));
 assert.throws(()=>policy.plan({},{}));
});
test('R2 image grant requires App Check and verified ownership',async()=>{
 const f={https:{HttpsError:Error}};
 await assert.rejects(media.image(null,f,input,ctx),/failed-precondition/);
 const q={collection:()=>q,doc:()=>q,runTransaction:fn=>fn({get:async()=>({data:()=>({ownerId:'other'})})})};
 await assert.rejects(media.image(q,f,input,{...ctx,app:{}}),/permission-denied/);
});
test('Worker validates grant, image header, replay, deletion, origin and video duration',async()=>{
 const {default:worker}=await import('../../cloudflare/worker.mjs');
 process.env.MEDIA_UPLOAD_ORIGIN='https://media.example.org';
 process.env.MEDIA_SECRET='X'.repeat(40);
 const store=new Map();
 const env={MEDIA_SECRET:process.env.MEDIA_SECRET,WEB_ORIGINS:'https://monomart.in',MEDIA:{
   put:async(k,b,o)=>{assert.equal(o.onlyIf.etagDoesNotMatch,'*');if(store.has(k))return null;store.set(k,b);return {};},
   delete:async k=>store.delete(k)}};
 const id='01234567-89ab-cdef-0123-456789abcdef',key='images/s/'+id;
 const bytes=Buffer.alloc(600);bytes.set([255,216,255]);
 const call=async (url,method='PUT',headers={})=>(await worker.fetch(new Request(url,{method,
   body:method==='PUT'?bytes:undefined,headers:{'content-length':String(bytes.length),...headers}}),env)).status;
 const grant=media.ticket(key);
 assert.equal(await call(grant.publicUrl),403);
 assert.equal(await call(grant.uploadUrl,'PUT',{origin:'https://seller.monomart.in'}),403);
 assert.equal(await call(grant.uploadUrl),201);assert.equal(await call(grant.uploadUrl),409);
 assert.equal(await call(grant.uploadUrl,'DELETE'),403);
 assert.equal(await call(media.ticket(key,'DELETE').uploadUrl,'DELETE'),204);
 bytes.fill(0);assert.equal(await call(grant.uploadUrl),415);
 assert.equal(await call(media.ticket('products/videos/s/p/'+id+'.mp4').uploadUrl),422);
});

function mockWallet(){
 let version=1;
 const q={
   doc:id=>({id,get:async()=>({data:()=>({payoutProvider:'union_bank_bulk',verificationProvider:'union_bank_manual'})})}),
   where(){return this;},orderBy(){return this;},limit(){return this;},
   async get(){return {empty:false,docs:[{id:'r',updateTime:version,data:()=>({payoutProvider:'union_bank_bulk',
     paymentMethod:'bank',status:'approved',accountNumberEncrypted:'0000000001',accountHolderName:'Test User',
     ifscCode:'TEST0123456',amount:300})}]};}
 };
 const db={collection:()=>q,batch(){
   let guard;
   return {create(){},update(ref,body,precondition){guard=precondition.lastUpdateTime;},
     async commit(){assert.equal(guard,version,'stale export');version++;}};
 }};
 const modules={'firebase-admin':{firestore:Object.assign(()=>db,{Timestamp:{now:()=>0}})},
   'firebase-functions':{https:{onCall:f=>f,HttpsError:Error},firestore:{document:()=>({onCreate:f=>f})}},
   './payments/security/accountSecurity':{decrypt:v=>v},'./union_policy':policy,
   './app_branding.json':{name:'Test'},'./union_bank_verification':{queuePayoutMethod:()=>true}};
 const api={};
 vm.runInNewContext(fs.readFileSync(require.resolve('../wallet_withdraw_union_bulk_patch'),'utf8'),
   {exports:api,require:id=>{assert.ok(modules[id],id);return modules[id];}});
 return api;
}
test('bank verification blocks UPI and signed out users',async()=>{
 const api=mockWallet();
 await assert.rejects(api.savePayoutMethod({paymentMethod:'upi'},ctx));
 await assert.rejects(api.savePayoutMethod({paymentMethod:'bank'},{}));
 assert.equal(await api.savePayoutMethod({paymentMethod:'bank'},ctx),true);
});
test('two simultaneous CSV exports commit only once',async()=>{
 const api=mockWallet();
 await assert.rejects(api.adminGenerateUnionBulkFile({},{}));
 const results=await Promise.allSettled([1,2].map(()=>api.adminGenerateUnionBulkFile({},ctx)));
 const ok=results.filter(r=>r.status==='fulfilled');
 assert.equal(ok.length,1,String(results[0].reason));
 assert.equal(ok[0].value.count,1);
 assert.match(results.find(r=>r.status==='rejected').reason.message,/stale export/);
});
