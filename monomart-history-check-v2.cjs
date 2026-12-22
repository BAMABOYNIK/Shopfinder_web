'use strict';
// Run alongside monomart-live-history.cjs. Only its JSON data is read.
const fs=require('node:fs'),path=require('node:path');
const referral='lib/app/modules/customer/referral_services_screen/referral_services_controller.dart';
const files=[referral,
'lib/app/modules/customer/customer_engagement/customer_engagement_screen.dart',
'lib/app/modules/customer/redeem_request_screen/redeem_request_controller.dart',
'lib/app/modules/shop_recharge/recharge_page.dart',
'lib/app/modules/shopkeeper/order_requests/order_requests_screen.dart',
'lib/app/modules/shopkeeper/product_enquiries/product_enquiries_screen.dart',
'lib/app/modules/shopkeeper/product_enquiries/product_enquiry_analytics_controller.dart',
'lib/app/widgets/live_history.dart','test/live_history_test.dart'];
function requireSafe(ok,msg){if(!ok)throw Error(msg)}
function fix(s){
 const check=(ok,msg)=>requireSafe(ok,referral+' — '+msg+'. Keep this file for review.');
 const only=(re,name)=>{const matches=[...s.matchAll(re)];check(matches.length===1,name);return matches[0]};
 const setup=only(/^([ \t]*)void\s+_setupFirebaseListeners\s*\(\s*\)\s*\{/gm,'unexpected listener method');
 const close=only(/^([ \t]*)void\s+onClose\s*\(\s*\)\s*\{/gm,'unexpected onClose');
 const start=setup.index+setup[0].length;
 const end=s.indexOf('\n'+setup[1]+'}',start);
 check(end>start&&end<close.index,'unexpected listener layout');
 const body=s.slice(start,end);
 const cleanup=s.slice(close.index);
 const flat=s.replace(/\s+/g,'');
 if(s.includes('_referralWatches')){
   check(flat.includes('final_referralWatches=<StreamSubscription<dynamic>>[];')&&
    (body.match(/_referralWatches\.add\(\s*FirebaseFirestore\.instance/g)||[]).length===3&&
    (body.match(/\.listen\s*\(/g)||[]).length===3&&
    (body.match(/if\s*\(isClosed\)\s*return;/g)||[]).length===3&&
    cleanup.replace(/\s+/g,'').includes('for(finalsubin_referralWatches){unawaited(sub.cancel());}_referralWatches.clear();'),'partial listener cleanup');
   return s;
 }
 check(s.includes("import 'dart:async';")&&cleanup.includes('super.onClose();'),'async import or lifecycle missing');
 check(!/\/\*|\*\//.test(body)&&!/(StreamSubscription|\.bindStream\s*\()/.test(s),'custom subscriptions or commented blocks');
 const heads=[...body.matchAll(/^([ \t]*)FirebaseFirestore\.instance\s*\.collection\(\s*['"](users|referralEarnings|redeemRequests)['"]\s*\)/gm)];
 check(heads.map(h=>h[2]).join(',')==='users,referralEarnings,redeemRequests'&&(body.match(/\.listen\s*\(/g)||[]).length===3,'listener structure differs');
 let result=body;
 for(let i=2;i>=0;i--){
   const h=heads[i],at=h.index+h[1].length;
   const section=body.slice(at,heads[i+1]?.index??body.length);
   const match=/\.snapshots\s*\(\s*\)\s*\.listen\s*\(\s*\(\s*snapshot\s*\)\s*\{/.exec(section);
   check(match&&!/[;{}]/.test(section.slice(0,match.index))&&!section.includes('isClosed'),'custom listener '+h[2]);
   const tails=[...section.matchAll(/^([ \t]*)\}\s*\)\s*;/gm)].filter(m=>m.index>match.index&&section.slice(m.index+m[0].length).replace(/\/\/[^\n]*/g,'').trim()==='');
   check(tails.length===1,'unexpected end of '+h[2]);
   const tail=tails[0],opening=match.index+match[0].length;
   const semi=at+tail.index+tail[0].length-1;
   result=result.slice(0,semi)+')'+result.slice(semi);
   result=result.slice(0,at+opening)+'\n'+tail[1]+'  if (isClosed) return;'+result.slice(at+opening);
   result=result.slice(0,at)+'_referralWatches.add('+result.slice(at);
 }
 const c=close.index+close[0].length;
 const updated=s.slice(0,setup.index)+setup[1]+'final _referralWatches = <StreamSubscription<dynamic>>[];\n\n'+s.slice(setup.index,start)+result+s.slice(end,c)+
 '\n    for (final sub in _referralWatches) {\n      unawaited(sub.cancel());\n    }\n    _referralWatches.clear();'+s.slice(c).replace(/^\n[ \t]*\/\/ TODO: implement onClose(?=\n)/,'');
 return fix(updated);
}
function read(f){
 let here='.';
 for(const part of f.split('/')){
   here=path.join(here,part);
   const stat=fs.lstatSync(here,{throwIfNoEntry:false});
   if(!stat)return null;
   requireSafe(!stat.isSymbolicLink(),'Linked path: '+here);
 }
 const bytes=fs.readFileSync(f),s=bytes.toString('utf8');
 requireSafe(bytes.equals(Buffer.from(s)),'Invalid UTF8: '+f);
 return s;
}
function run(){
 const [mode,opt,...extra]=process.argv.slice(2);
 requireSafe(['android','web'].includes(mode)&&!extra.length&&(!opt||opt==='--check'),'Usage: node monomart-history-check-v2.cjs web|android [--check]');
 const main=read('lib/main.dart');
 requireSafe(main&&fs.existsSync('pubspec.yaml')&&main.includes(mode==='web'?'WebUploadCheck.beforeFirebase':'force_update_gate.dart')&&(mode==='web')===main.includes('WebUploadCheck.beforeFirebase'),'Check project root and platform');
 const src=read('monomart-live-history.cjs');
 requireSafe(src,'Keep monomart-live-history.cjs in this folder.');
 const json=src.match(/const\s+patches\s*=\s*(\{[\s\S]*?\})\s*;\s*(?:function run\b|$)/);
 requireSafe(json,'Unexpected original installer format');
 const data=JSON.parse(json[1])[mode];
 requireSafe(data&&files.every(f=>Object.hasOwn(data,f))&&Object.keys(data).length===9,'Unexpected original file list');
 const plan=[];
 for(const f of files){
  const raw=read(f),before=raw?.replace(/^\uFEFF/,'').replace(/\r\n/g,'\n');
  let after=before;
  const patch=data[f];
  if(f===referral){
    requireSafe(raw!==null,'Missing '+f);
    after=fix(before);
    console.log('Referral listeners: '+(after===before?'cleanup already present':'3 verified for cleanup'));
  }else if(typeof patch==='string'){
    requireSafe(files.slice(-2).includes(f)&&(raw===null||before===patch),'Local file differs: '+f);
    after=patch;
  }else{
    requireSafe(raw!==null&&Array.isArray(patch),'Missing source or patch: '+f);
    for(const [i,[a,b]] of patch.entries()){
      const pos=after.indexOf(a);
      if((pos<0||b.includes(a))&&after.includes(b)&&after.indexOf(b)===after.lastIndexOf(b))continue;
      requireSafe(pos>=0&&pos===after.lastIndexOf(a)&&!after.includes(b),'Local source differs: '+f+' section '+(i+1));
      after=after.slice(0,pos)+b+after.slice(pos+a.length);
    }
  }
  if(before!==after)plan.push({f,raw,next:(raw?.startsWith('\uFEFF')?'\uFEFF':'')+(raw?.includes('\r\n')?after.replace(/\n/g,'\r\n'):after)});
 }
 console.log('Compatible. Files to update: '+plan.length);
 if(opt||!plan.length)return;
 const dir=path.resolve('before-history-v2-'+Date.now());
 fs.mkdirSync(dir);console.log('Backup: '+dir);
 fs.writeFileSync(path.join(dir,'manifest.json'),JSON.stringify(plan.map(({f,raw})=>({file:f,added:raw===null})),null,2));
 for(const {f,raw} of plan)if(raw!==null){
   const dest=path.join(dir,f);
   fs.mkdirSync(path.dirname(dest),{recursive:true});fs.writeFileSync(dest,raw,{flag:'wx'});
 }
 const done=[];
 try{
  for(const item of plan){
   const {f,raw,next}=item;
   fs.mkdirSync(path.dirname(f),{recursive:true});
   requireSafe(read(f)===raw,'Changed during installation: '+f);
   const fd=fs.openSync(f,raw===null?'wx':'r+');
   done.push(item);
   try{fs.ftruncateSync(fd);fs.writeFileSync(fd,next);}finally{fs.closeSync(fd)}
   requireSafe(read(f)===next,'Verification failed: '+f);
  }
 }catch(e){
   for(const {f,raw} of done.reverse())try{if(raw===null)fs.unlinkSync(f);else fs.writeFileSync(f,raw)}catch(err){console.error('Restore manually: '+f,err.message)}
   throw e;
 }
 console.log('Installed. No deployment made.');
}
if(require.main===module)try{run()}catch(e){console.error(e.message);process.exitCode=1}
module.exports={fix,files};
