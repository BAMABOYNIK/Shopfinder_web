// Lazy-load the encoder only for a seller with a large, browser-playable clip.
window.monomartEncodeVideo = async bytes => {
  if (bytes.length<=4194304 || !window.VideoEncoder || !window.VideoDecoder) return null;
  try {
    const encoder=await import('./video-encoder.mjs');
    return await encoder.transcode(bytes);
  }catch(_){return null;}
};
window.monomartResize = async (bytes,edge,quality) => {
  if (!window.createImageBitmap || bytes.length<1024) return null;
  const jpg=bytes[0]===255&&bytes[1]===216;
  const png=bytes[0]===137&&bytes[1]===80&&bytes[2]===78&&bytes[3]===71;
  if(!jpg&&!png)return null;
  let bitmap;
  try{
    bitmap=await createImageBitmap(new Blob([bytes]),{imageOrientation:'from-image'});
    const scale=Math.min(1,edge/Math.max(bitmap.width,bitmap.height));
    if(scale===1&&bytes.length<=400000)return null;
    const canvas=document.createElement('canvas');
    canvas.width=Math.max(1,Math.round(bitmap.width*scale));
    canvas.height=Math.max(1,Math.round(bitmap.height*scale));
    const ctx=canvas.getContext('2d');
    ctx.imageSmoothingQuality='high';
    ctx.drawImage(bitmap,0,0,canvas.width,canvas.height);
    const blob=await new Promise(resolve=>canvas.toBlob(resolve,png?'image/png':'image/jpeg',quality));
    if(!blob||!blob.size||blob.size>=bytes.length)return null;
    return new Uint8Array(await blob.arrayBuffer());
  }catch(_){return null;}finally{bitmap?.close();}
};

window.monomartFinalizeRecording = async bytes => {
  const encoder = await import('./video-encoder.mjs');
  return encoder.finalizeRecording(bytes);
};
