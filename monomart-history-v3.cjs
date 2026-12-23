'use strict';
// Local only. Read the original data table, never execute the old installer.
const fs=require('node:fs'), path=require('node:path'), crypto=require('node:crypto');
const base='lib/app/modules/';
const referral=base+'customer/referral_services_screen/referral_services_controller.dart';
const approved={
 web:'99ce09a20ad94b1d1a56110ea6fdd43a2900949c7005eab70f04bb0dab56391e',
 android:'2736171da6cfebe44905b52ffafd867e060b2d53b850da4dd1590e5423967bf0'
};
const targets=['customer/customer_engagement/customer_engagement_screen.dart',
 'customer/redeem_request_screen/redeem_request_controller.dart',
 'shop_recharge/recharge_page.dart',
 'shopkeeper/order_requests/order_requests_screen.dart',
 'shopkeeper/product_enquiries/product_enquiries_screen.dart',
 'shopkeeper/product_enquiries/product_enquiry_analytics_controller.dart'].map(s=>base+s);
const additions=['lib/app/widgets/live_history.dart','test/live_history_test.dart'];
function ensure(ok,msg){if(!ok)throw Error(msg)}
function read(file){
 let here='.';
 for(const part of file.split('/')){
  here=path.join(here,part);
  const stat=fs.lstatSync(here,{throwIfNoEntry:false});
  if(!stat)return null;
  ensure(!stat.isSymbolicLink(),'Linked path: '+here);
 }
 const buf=fs.readFileSync(file),s=buf.toString('utf8');
 ensure(buf.equals(Buffer.from(s)),'Invalid UTF-8: '+file);
 return s;
}
function normalize(s){return s?.replace(/^\uFEFF/,'').replace(/\r\n/g,'\n')}
function update(before,patch){
 ensure(before!==undefined&&Array.isArray(patch)&&patch.length,'Missing file or unexpected patch');
 let next=before;
 for(const [i,pair] of patch.entries()){
  ensure(Array.isArray(pair)&&pair.length===2&&pair.every(s=>typeof s==='string'&&s.length),'Unexpected patch section');
  const [old,changed]=pair;
  const pos=next.indexOf(old);
  if((pos<0||changed.includes(old))&&next.includes(changed)&&next.indexOf(changed)===next.lastIndexOf(changed))continue;
  ensure(pos>=0&&pos===next.lastIndexOf(old)&&!next.includes(changed),'Local difference at section '+(i+1));
  next=next.slice(0,pos)+changed+next.slice(pos+old.length);
 }
 return next;
}
function run(){
 const [mode,flag,...extra]=process.argv.slice(2);
 ensure(['web','android'].includes(mode)&&!extra.length&&(!flag||flag==='--check'),'Usage: node monomart-history-v3.cjs web|android [--check]');
 const main=read('lib/main.dart');
 ensure(main&&fs.existsSync('pubspec.yaml')&&main.includes(mode==='web'?'WebUploadCheck.beforeFirebase':'force_update_gate.dart')&&(mode==='web')===main.includes('WebUploadCheck.beforeFirebase'),'Check Flutter root and platform.');
 const src=read('monomart-live-history.cjs');
 ensure(src,'Keep monomart-live-history.cjs in the project folder.');
 const match=src.match(/const\s+patches\s*=\s*(\{[\s\S]*?\})\s*;\s*function\s+run\s*\(/);
 ensure(match,'Unrecognized original installer format.');
 const data=JSON.parse(match[1])[mode];
 const files=[...targets,...additions];
 ensure(data&&Object.keys(data).length===9&&[...files,referral].every(f=>Object.hasOwn(data,f)),'Unexpected file list in original installer.');
 const controller=normalize(read(referral));
 ensure(controller&&crypto.createHash('sha256').update(controller).digest('hex')===approved[mode],'Referral controller differs from reviewed '+mode+' upload. Check project and platform.');
 console.log('Referral controller verified. Existing pagination and cleanup preserved.');
 const plan=[],errors=[];
 for(const file of files){
  try{
   const raw=read(file),before=normalize(raw),patch=data[file];
   let after;
   if(additions.includes(file)){
     ensure(typeof patch==='string'&&patch.length&&(raw===null||before===patch),'Different existing helper or test');
     after=patch;
   }else{
     after=update(before,patch);
     if(after!==before)ensure(!/\bHistoryWindow\s*[<(]|resource_pages\.dart|\bliveHistory\s*\(/.test(before),'Existing pagination needs review');
   }
   if(after===before){console.log('Already applied: '+file);continue;}
   const next=(raw?.startsWith('\uFEFF')?'\uFEFF':'')+(raw?.includes('\r\n')?after.replace(/\n/g,'\r\n'):after);
   plan.push({file,raw,next});
  }catch(e){errors.push(file+' — '+e.message)}
 }
 ensure(!errors.length,'No changes made.\n'+errors.join('\n'));
 console.log('Compatible. Files to update: '+plan.length);
 if(flag||!plan.length)return;
 const dir=path.resolve('before-history-v3-'+Date.now());
 fs.mkdirSync(dir);
 console.log('Backup: '+dir);
 fs.writeFileSync(path.join(dir,'manifest.json'),JSON.stringify(plan.map(({file,raw})=>({file,added:raw===null})),null,2));
 for(const {file,raw} of plan)if(raw!==null){
   const dest=path.join(dir,file);
   fs.mkdirSync(path.dirname(dest),{recursive:true});
   fs.writeFileSync(dest,raw,{flag:'wx'});
 }
 const done=[];
 try{
  for(const item of plan){
   const {file,raw,next}=item;
   fs.mkdirSync(path.dirname(file),{recursive:true});
   ensure(read(file)===raw,'Changed during installation: '+file);
   const fd=fs.openSync(file,raw===null?'wx':'r+');
   done.push(item);
   try{fs.ftruncateSync(fd);fs.writeFileSync(fd,next);}finally{fs.closeSync(fd)}
   ensure(read(file)===next,'Verification failed: '+file);
  }
 }catch(e){
  for(const {file,raw} of done.reverse())try{if(raw===null)fs.unlinkSync(file);else fs.writeFileSync(file,raw)}catch(err){console.error('Restore manually: '+file,err.message)}
  throw e;
 }
 console.log('Installed '+plan.length+' files. No deployment made.');
}
if(require.main===module)try{run()}catch(e){console.error(e.message);process.exitCode=1}
module.exports={referral,targets,additions};
