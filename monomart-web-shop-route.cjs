'use strict';
// Monomart web only. Reads local source, checks versions, backs up changes, never deploys.
// Pass --check for a read-only check. Run from Monomart_Web_Updated.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),zlib=require('node:zlib');
const hash=s=>crypto.createHash('sha256').update(s).digest('hex');
const changes={
 "lib/app/routes/app_routes.dart": [
  "4891647a84b6d8af0e912286d0ee4019b6f8da65801484541f21d559d46c9109",
  "f98a41d7d456b3d8b413029dda11def301550ce43a878ee5e7f091526ea76540",
  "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"
 ],
 "test/shop_route_gate_test.dart": [
  null,
  "a6db866428c5fa15069619f9ca11d4dc96baa5b6ef654e051591524ce8879fef",
  "H4sIAAAAAAACA5VUwW7bMAy95yt4qh0giLGru3Rol63NIW3RDOhhKAzFZmytsqVJcrOgyL+XsmzHWVusCxCDJkXyvUfKvFRSWwgUSx9ZjvFG1NaijkpGT87ENGPaBqcj/va5xKKx0fDlvYQcbUT/98KmkGrDq4xaM6WijFkWlTJDYSIXShr7g8l0thZoorQ2Vpbk7IxkyzPCcIgkGtOC6RyTnPh+sLyWNRF1ZuLNLm/0JHkGJeNVOIbnEYDT4963DIMVVYEmARQzBg3YAiGVmjBYWMzBysZjUD+hBhQ852suuN2BAxdMIKSSvijqCdljYGZXpU0roEqVsUAAZhCsrm5uP11cLJY/ruYEzIWJABNt/xmcK3XnsbcUDK9ygfcFavRtAEJF5McwOwNnTCtWUuYwtVPROGpztIwLM2mSx75nFMGiMsrxc8w09gg2LLVS72DLbUEOKGVdWYIA37kmflIjSE1SPjof5WVm2lQUpAR8bfvetcO7dE6nke/KtozbVqapqkvlR9DRukS7bJebqHRegIJKxq2Kq5RtNlJk4XjSx6nELelgYvjZ+5pqzhsOXABOqtgzbWSbHEWdmjG0KzL8OQo0G5/nToVuwm/SPf0rVaOtdfUK/fGx/RDHgNlDZ46PpvdKx/MqW6G1ArvCG5pR6BeLgNUlVrSAFXy+Wf+imZ91Orn1WLr7G7qbtMhi2tK+Pc866znw4cDFe6zPrfVw0Is0n1p5TcJm4UDkHgONqDN7Bf5NBgD/uFU9jLL5JnhMB7EORA0smYKTk9415eZbqei+fqHgdS0ExIC/ayZMOCDct3M01vSJCf8D5J6ee7L3oxflvNbWuQUAAA=="
 ]
};
function run(){
  const target=JSON.parse(fs.readFileSync('.firebaserc','utf8').replace(/^\uFEFF/,'')).targets?.['shopapp-cf253']?.hosting?.app;
  if(!target?.includes('monomart')||!fs.existsSync('tool/build_web.ps1')||!fs.existsSync('lib/app/data/services/web_upload_check.dart'))
    throw Error('Use the updated Monomart_Web_Updated project with the web App Check and product patches.');
  const plan=[],conflicts=[];
  for(const [file,[before,after,payload]] of Object.entries(changes)){
    const exists=fs.existsSync(file);
    const raw=exists?fs.readFileSync(file,'utf8'):'';
    const value=exists?hash(raw.replace(/^\uFEFF/,'').replace(/\r\n/g,'\n')):null;
    if(value===after)continue;
    if(value!==before){conflicts.push(file);continue;}
    const result=zlib.gunzipSync(Buffer.from(payload,'base64')).toString('utf8');
    if(hash(result)!==after)throw Error('File verification failed: '+file);
    const content=(raw.startsWith('\uFEFF')?'\uFEFF':'')+(raw.includes('\r\n')?result.replace(/\n/g,'\r\n'):result);
    plan.push({file,content,exists});
  }
  if(conflicts.length)throw Error('Local differences found. Nothing changed.\n'+conflicts.join('\n'));
  if(!plan.length)return console.log('Upgrade already installed.');
  if(process.argv.includes('--check'))return console.log('Compatible. Files to update: '+plan.length);
  if(process.argv.length>2)throw Error('Only --check is supported.');
  const dir=path.resolve('before-web-shop-route-'+Date.now());
  fs.mkdirSync(dir);
  for(const {file,exists} of plan)if(exists){
    fs.mkdirSync(path.dirname(path.join(dir,file)),{recursive:true});
    fs.copyFileSync(file,path.join(dir,file));
  }
  fs.writeFileSync(path.join(dir,'new-files.json'),JSON.stringify(plan.filter(p=>!p.exists).map(p=>p.file),null,2));
  console.log('Backup:',dir);
  const touched=[];
  try{
    for(const item of plan){
      const {file,content,exists}=item;
      fs.mkdirSync(path.dirname(file),{recursive:true});
      const fd=fs.openSync(file,exists?'w':'wx');
      touched.push(item);
      try{fs.writeFileSync(fd,content);}finally{fs.closeSync(fd);}
      if(fs.readFileSync(file,'utf8')!==content)throw Error('Verification failed: '+file);
    }
  }catch(e){
    for(const {file,exists} of touched.reverse()){
      if(exists)fs.copyFileSync(path.join(dir,file),file);
      else fs.unlinkSync(file);
    }
    throw e;
  }
  console.log('Shop route fix installed. Files updated: '+plan.length+'. No deployment made.');
}
try{run()}catch(e){console.error(e.message);process.exitCode=1}
