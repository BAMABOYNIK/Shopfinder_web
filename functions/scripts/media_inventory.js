// Audit a shop against an exported R2 listing. No delete capability.
'use strict';
const fs=require('node:fs'),admin=require('firebase-admin');
const [projectId,shopId,listing,origin]=process.argv.slice(2);
if(!projectId||!/^[\w-]{1,128}$/.test(shopId||'')||!listing||!/^https:\/\/[a-z0-9.-]+$/.test(origin||'')){
  throw Error('Expected PROJECT_ID SHOP_ID LISTING.json https://media.example.org');
}
admin.initializeApp({projectId});
async function audit(){
 const refs=new Set(),db=admin.firestore();
 const q=db.collection('products').where('shopId','==',shopId)
   .select('mainImage','galleryImages','videoUrl','videoPendingToken');
 for await(const doc of q.stream()){
   const d=doc.data();
   for(const url of [d.mainImage,d.videoUrl,...(Array.isArray(d.galleryImages)?d.galleryImages:[])]){
     if(typeof url==='string'&&url.startsWith(origin+'/'))refs.add(url.slice(origin.length+1).split('?')[0]);
   }
   if(d.videoPendingToken)refs.add('products/videos/'+shopId+'/'+doc.id+'/'+d.videoPendingToken+'.mp4');
 }
 const contents=JSON.parse(fs.readFileSync(listing,'utf8')).Contents;
 if(!Array.isArray(contents))throw Error('Expected an S3 list-objects-v2 JSON export');
 for(const {Key,Size,LastModified} of contents){
   if(typeof Key!=='string'||!(Key.startsWith('images/'+shopId+'/')||Key.startsWith('products/videos/'+shopId+'/')))continue;
   if(Date.parse(LastModified)<Date.now()-7*86400000&&!refs.has(Key)){
     console.log(JSON.stringify({review:Key,bytes:Size}));
   }
 }
}
audit().catch(e=>{console.error(e.message);process.exitCode=1;});
