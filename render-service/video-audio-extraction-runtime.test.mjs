import assert from 'node:assert/strict';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawn } from 'node:child_process';

function run(bin,args){
  return new Promise((resolve,reject)=>{
    const child=spawn(bin,args,{stdio:['ignore','pipe','pipe']});
    let stdout='',stderr='';
    child.stdout.on('data',d=>stdout+=d);
    child.stderr.on('data',d=>stderr+=d);
    child.on('error',reject);
    child.on('close',code=>code===0?resolve({stdout,stderr}):reject(new Error(bin+' exited '+code+'\\n'+stderr)));
  });
}

const dir=await mkdtemp(join(tmpdir(),'creatoros-audio-extract-'));
try{
  const input=join(dir,'input.mp4');
  const output=join(dir,'extracted.wav');
  await run('ffmpeg',['-hide_banner','-loglevel','error','-f','lavfi','-i','testsrc=size=320x240:rate=30','-f','lavfi','-i','sine=frequency=997:sample_rate=48000:duration=2','-t','2','-map','0:v:0','-map','1:a:0','-c:v','libx264','-pix_fmt','yuv420p','-c:a','aac','-shortest',input]);
  await run('ffmpeg',['-hide_banner','-loglevel','error','-i',input,'-map','0:a:0','-vn','-c:a','pcm_s16le','-ar','48000','-ac','2',output]);
  const probe=await run('ffprobe',['-v','error','-select_streams','a:0','-show_entries','stream=codec_name,sample_rate,channels,duration','-of','json',output]);
  const stream=JSON.parse(probe.stdout).streams?.[0];
  assert.equal(stream?.codec_name,'pcm_s16le');
  assert.equal(stream?.sample_rate,48000);
  assert.equal(stream?.channels,2);
  assert.ok(Number(stream?.duration)>1.9 && Number(stream?.duration)<2.1);
  console.log('CreatorOS video audio extraction runtime QA: PASS');
}finally{
  await rm(dir,{recursive:true,force:true});
}
