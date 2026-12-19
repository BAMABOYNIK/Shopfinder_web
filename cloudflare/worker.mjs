import {Buffer} from 'node:buffer';
import mp4 from '../functions/mp4_duration.js';
const encode=new TextEncoder();
async function verify(method,key,url,secret){
  const exp=url.searchParams.get('exp'),sig=url.searchParams.get('sig');
  if(!secret||secret.length<32||!/^\d{13}$/.test(exp)||Date.now()>Number(exp)||! /^[0-9a-f]{64}$/.test(sig))return false;
  const k=await crypto.subtle.importKey('raw',encode.encode(secret),{name:'HMAC',hash:'SHA-256'},false,['verify']);
  return crypto.subtle.verify('HMAC',k,Buffer.from(sig,'hex'),encode.encode([method,key,exp].join('\n')));
}
export default {async fetch(req,env){
  const url=new URL(req.url),key=url.pathname.slice(1),m=req.method;
  const origin=req.headers.get('Origin');
  const cors={'access-control-allow-origin':'*','access-control-allow-methods':'PUT,GET,HEAD,OPTIONS','access-control-allow-headers':'Content-Type,Range','x-content-type-options':'nosniff'};
  const respond=(status=204)=>new Response(null,{status,headers:cors});
  if(!/^(images\/[\w-]{1,128}\/[a-f0-9-]{36}|products\/videos\/[\w-]{1,120}\/[\w-]{1,120}\/[a-f0-9-]{36}\.mp4)$/.test(key))return respond(404);
  if(m==='GET'||m==='HEAD'){
    const o=m==='HEAD'?await env.MEDIA.head(key):await env.MEDIA.get(key,{range:req.headers});
    if(!o)return respond(404);
    const headers=new Headers(cors);
    o.writeHttpMetadata(headers);
    headers.set('etag',o.httpEtag);headers.set('accept-ranges','bytes');
    headers.set('content-length',String(o.size));
    if(o.customMetadata?.seconds)headers.set('x-duration',o.customMetadata.seconds);
    const r=o.range;
    if(r&&r.offset!==undefined&&r.length!==undefined){
      headers.set('content-range','bytes '+r.offset+'-'+(r.offset+r.length-1)+'/'+o.size);
      headers.set('content-length',String(r.length));
      return new Response(o.body,{status:206,headers});
    }
    return new Response(m==='HEAD'?null:o.body,{headers});
  }
  if(origin&&!env.WEB_ORIGINS.split(',').includes(origin))return respond(403);
  if(m==='OPTIONS')return respond();
  if(!['PUT','DELETE'].includes(m)||!await verify(m,key,url,env.MEDIA_SECRET))return respond(403);
  if(m==='DELETE'){await env.MEDIA.delete(key);return respond();}
  const size=Number(req.headers.get('Content-Length')),video=key.startsWith('products/');
  if(!Number.isSafeInteger(size)||size<12||size>(video?25:5)*1048576)return respond(413);
  const bytes=Buffer.from(await req.arrayBuffer());
  if(size!==bytes.length)return respond(400);
  let contentType,customMetadata={};
  if(video){
    const seconds=mp4.mp4DurationSeconds(bytes);
    if(size<512||!Number.isFinite(seconds)||seconds<=0||seconds>20)return respond(422);
    customMetadata.seconds=String(seconds);
    contentType=req.headers.get('Content-Type')==='video/quicktime'?'video/quicktime':'video/mp4';
  }else if(bytes.subarray(0,3).toString('hex')==='ffd8ff')contentType='image/jpeg';
  else if(bytes.subarray(0,8).toString('hex')==='89504e470d0a1a0a')contentType='image/png';
  else if(bytes.toString('ascii',0,4)==='RIFF'&&bytes.toString('ascii',8,12)==='WEBP')contentType='image/webp';
  else return respond(415);
  const o=await env.MEDIA.put(key,bytes,{onlyIf:{etagDoesNotMatch:'*'},customMetadata,
    httpMetadata:{contentType,cacheControl:'public,max-age=2592000,immutable'}});
  return respond(o?201:409);
}};
