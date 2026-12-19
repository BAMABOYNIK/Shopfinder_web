'use strict';
const channels={all:'monomart_all',customer:'monomart_customers',shopkeeper:'monomart_shopkeepers'};
exports.shopTopic=id=>'shop_'+Buffer.from(id).toString('base64url');
exports.feed=(tx,db,admin,ref,topic,data)=>tx.create(db.collection('announcementFeed').doc(ref.id),
  {...data,topic,createdAt:admin.firestore.FieldValue.serverTimestamp()});
exports.send=async (admin,ref,topic,content)=>{
  const {title,message:body,route='notifications',type,buttons=[],shopId=''}=content;
  const data={title,body,type,route,shopId,buttons:JSON.stringify(buttons),notificationId:ref.id,campaignId:ref.id,topicKey:topic};
  let status='push_failed';
  try{
    await admin.messaging().send({topic,data,android:{priority:'high'},
      apns:{headers:{'apns-push-type':'alert','apns-priority':'10'},
        payload:{aps:{alert:{title,body},sound:'default',mutableContent:true}}}});
    status='accepted';
  }catch(e){console.warn('Push not confirmed',ref.id,e.code);}
  // History has committed. A fallback send could duplicate the campaign.
  try{await ref.set({status,updatedAt:admin.firestore.FieldValue.serverTimestamp()},{merge:true});}
  catch(e){console.warn('Campaign receipt failed',ref.id,e.code);}
  return {success:true,delivery:'topic',status,campaignId:ref.id,recipientCount:null};
};
exports.adminCampaign=async(db,admin,uid,audience,data)=>{
  if(!Object.hasOwn(channels,audience))throw Error('Private audience');
  const topic=channels[audience], ref=db.collection('adminNotificationCampaigns').doc();
  const batch=db.batch();
  batch.create(ref,{...data,audience,campaignId:ref.id,createdBy:uid,status:'published',
    delivery:'topic',createdAt:admin.firestore.FieldValue.serverTimestamp()});
  exports.feed(batch,db,admin,ref,topic,data);
  await batch.commit();
  return exports.send(admin,ref,topic,data);
};
exports.web=async(admin,functions,data,ctx)=>{
  const fail=code=>{throw new functions.https.HttpsError(code,'Unable to sync browser alerts.');};
  if(!ctx.auth)fail('unauthenticated');
  const {token,topics,subscribe}=data||{};
  if(typeof token!=='string'||!token||token.length>4096||typeof subscribe!=='boolean'||!Array.isArray(topics)||
    !topics.length||topics.length>10||topics.some(t=>typeof t!=='string'||!/^(monomart_(all|customers|shopkeepers)|shop_[A-Za-z0-9_-]{1,800})$/.test(t)))fail('invalid-argument');
  const q=await admin.firestore().collection('users').doc(ctx.auth.uid).collection('fcmTokens').where('token','==',token).limit(1).get();
  if(q.docs[0]?.data().platform!=='web')fail('permission-denied');
  for(const t of new Set(topics)){
    const m=admin.messaging();
    const result=subscribe?await m.subscribeToTopic(token,t):await m.unsubscribeFromTopic(token,t);
    if(result.failureCount)fail('unavailable');
  }
  return {success:true};
};
