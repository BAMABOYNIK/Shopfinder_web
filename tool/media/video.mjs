// Mediabunny 1.66.8 under MPL-2.0, unmodified source at
// https://registry.npmjs.org/mediabunny/-/mediabunny-1.66.8.tgz
import {Input,BufferSource,MP4,QTFF,Output,BufferTarget,Mp4OutputFormat,Conversion} from 'mediabunny';

export async function transcode(bytes) {
  const input=new Input({source:new BufferSource(bytes),formats:[MP4,QTFF]});
  let timer,job;
  try {
    const track=await input.getPrimaryVideoTrack();
    if (!track) return null;
    const w=await track.getDisplayWidth(),h=await track.getDisplayHeight();
    const scale=Math.min(1,1280/Math.max(w,h),720/Math.min(w,h));
    const even=n=>Math.max(2,Math.round(n*scale/2)*2);
    const target=new BufferTarget();
    const output=new Output({format:new Mp4OutputFormat({fastStart:'in-memory'}),target});
    job=await Conversion.init({input,output,showWarnings:false,tracks:'all',
      video:{codec:'avc',width:even(w),height:even(h),fit:'contain',bitrate:1700000,forceTranscode:true},
      audio:{codec:'aac'}});
    if(!job.isValid||job.discardedTracks.length)return null;
    timer=setTimeout(()=>job.cancel().catch(()=>{}),45000);
    await job.execute();
    if(!target.buffer||target.buffer.byteLength>=bytes.byteLength)return null;
    const result=new Uint8Array(target.buffer);
    const check=new Input({source:new BufferSource(result),formats:[MP4]});
    try {
      if((await check.getAudioTracks()).length!==(await input.getAudioTracks()).length)return null;
      if(!(await check.getPrimaryVideoTrack()))return null;
      const before=await input.computeDuration(),after=await check.computeDuration();
      if(!Number.isFinite(after)||after<=0||after>20||Math.abs(after-before)>.25)return null;
      return result;
    }finally{check.dispose();}
  }finally{clearTimeout(timer);input.dispose();}
}

// Browser MediaRecorder can leave mvhd.duration at zero in fragmented MP4.
// Copy the original audio and video into a finalized file for upload.
export async function finalizeRecording(bytes) {
  const input=new Input({source:new BufferSource(bytes),formats:[MP4]});
  let job,timer;
  try {
    if(!await input.getPrimaryVideoTrack()) throw Error('No video track');
    const target=new BufferTarget();
    const output=new Output({format:new Mp4OutputFormat({fastStart:'in-memory'}),target});
    job=await Conversion.init({input,output,tracks:'all',showWarnings:false,copy:{mode:'forced'}});
    if(!job.isValid||job.discardedTracks.length) throw Error('Unsupported recording format');
    timer=setTimeout(()=>job.cancel().catch(()=>{}),15000);
    await job.execute();
    if(!target.buffer?.byteLength)throw Error('Empty recording');
    const result=new Uint8Array(target.buffer);
    const check=new Input({source:new BufferSource(result),formats:[MP4]});
    try{
      const seconds=await check.computeDuration();
      if(!Number.isFinite(seconds)||seconds<=0||!await check.getPrimaryVideoTrack()||
         (await check.getAudioTracks()).length!==(await input.getAudioTracks()).length||
         Math.abs(seconds-await input.computeDuration())>.25)throw Error('Incomplete recording');
      return result;
    }finally{check.dispose();}
  }finally{clearTimeout(timer);input.dispose();}
}
