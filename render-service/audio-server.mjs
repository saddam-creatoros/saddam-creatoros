import express from 'express';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {spawn} from 'node:child_process';
import multer from 'multer';

const app=express();
const root=path.resolve('./data-audio');
const uploads=path.join(root,'uploads');
const outputs=path.join(root,'outputs');
fs.mkdirSync(uploads,{recursive:true}); fs.mkdirSync(outputs,{recursive:true});
const upload=multer({dest:uploads,limits:{fileSize:2*1024*1024*1024}});
app.use(express.json({limit:'4mb'}));
app.use((req,res,next)=>{res.setHeader('Access-Control-Allow-Origin','*');res.setHeader('Access-Control-Allow-Headers','Content-Type');res.setHeader('Access-Control-Allow-Methods','GET,POST,DELETE,OPTIONS');if(req.method==='OPTIONS')return res.sendStatus(204);next();});
app.use('/outputs',express.static(outputs));
const jobs=new Map(), processes=new Map(), queue=[]; let active=null;
const presets={
 'Clean Voice':['highpass=f=70','lowpass=f=12000','afftdn=nr=12:nf=-35','acompressor=threshold=-18dB:ratio=3:attack=8:release=80:makeup=2','loudnorm=I=-16:LRA=7:TP=-1.5'],
 'Noise Remove':['afftdn=nr=18:nf=-30','loudnorm=I=-16:LRA=7:TP=-1.5'],
 'Normalize':['loudnorm=I=-16:LRA=7:TP=-1.5'],
 'Podcast Master':['highpass=f=70','afftdn=nr=10:nf=-35','acompressor=threshold=-20dB:ratio=3:attack=5:release=80:makeup=3','equalizer=f=300:t=q:w=1:g=-1','equalizer=f=3000:t=q:w=1:g=2','loudnorm=I=-16:LRA=7:TP=-1.5'],
 'Music Master':['acompressor=threshold=-12dB:ratio=2:attack=10:release=100:makeup=1','loudnorm=I=-14:LRA=11:TP=-1.0']
};
function enqueue(j){queue.push(j);pump();}
async function pump(){if(active||!queue.length)return;active=queue.shift();active.status='processing';try{await runJob(active);active.status='done';active.output=`/outputs/${active.id}.${active.ext}`;}catch(e){if(active.status!=='cancelled'){active.status='error';active.error=e.message;}}finally{active=null;pump();}}
function run(cmd,args,id){return new Promise((resolve,reject)=>{const p=spawn(cmd,args);processes.set(id,p);let err='';p.stderr.on('data',b=>{err=(err+b.toString()).slice(-12000)});p.on('error',e=>{processes.delete(id);reject(e)});p.on('close',code=>{processes.delete(id);if(jobs.get(id)?.status==='cancelled')return reject(new Error('cancelled'));code===0?resolve():reject(new Error(err.slice(-5000)))})})}

function safeSource(sourcePath){
 const resolved=path.resolve(String(sourcePath||''));
 const base=path.resolve(uploads)+path.sep;
 if(!resolved.startsWith(base)) throw new Error('Invalid audio source');
 if(!fs.existsSync(resolved)) throw new Error('Audio source not found');
 return resolved;
}
function makeVolumeExpression(keys){
 const points=(keys||[]).filter(k=>Number.isFinite(Number(k.time))&&Number.isFinite(Number(k.value))).sort((a,b)=>Number(a.time)-Number(b.time));
 if(!points.length)return null;
 if(points.length===1)return String(Math.max(0,Math.min(2,Number(points[0].value))));
 let expr=String(Math.max(0,Math.min(2,Number(points.at(-1).value))));
 for(let i=points.length-2;i>=0;i--){const t=Number(points[i].time),t2=Number(points[i+1].time),v=Number(points[i].value),v2=Number(points[i+1].value);const slope=(v2-v)/Math.max(.001,t2-t);const segment=`if(between(t,${t},${t2}),${v}+(${slope.toFixed(8)})*(t-${t}),${expr})`;expr=segment;}
 return expr;
}
function makeAutomationExpression(keys,fallback){
 const points=(keys||[]).filter(k=>Number.isFinite(Number(k.time))&&Number.isFinite(Number(k.value))).sort((a,b)=>Number(a.time)-Number(b.time));
 if(!points.length)return String(fallback);
 if(points.length===1)return String(Number(points[0].value));
 let expr=String(Number(points.at(-1).value));
 for(let i=points.length-2;i>=0;i--){const t=Number(points[i].time),t2=Number(points[i+1].time),v=Number(points[i].value),v2=Number(points[i+1].value);const slope=(v2-v)/Math.max(.001,t2-t);expr=`if(between(t,${t},${t2}),${v}+(${slope.toFixed(8)})*(t-${t}),${expr})`;}
 return expr;
}

function waveform(sourcePath,samples=240){
 return new Promise((resolve,reject)=>{
  const input=safeSource(sourcePath); const n=Math.max(32,Math.min(1000,Number(samples)||240));
  const p=spawn('ffmpeg',['-v','error','-i',input,'-vn','-ac','1','-ar','8000','-f','s16le','pipe:1']); const chunks=[]; let err='';
  p.stdout.on('data',b=>chunks.push(b)); p.stderr.on('data',b=>err=(err+b.toString()).slice(-3000));
  p.on('error',reject); p.on('close',code=>{if(code!==0)return reject(new Error(err||'waveform extraction failed'));const buf=Buffer.concat(chunks);const total=Math.floor(buf.length/2);if(!total)return resolve([]);const bin=Math.max(1,Math.floor(total/n));const peaks=[];for(let i=0;i<n;i++){const a=i*bin,b=Math.min(total,(i+1)*bin);let m=0;for(let j=a;j<b;j++){const v=Math.abs(buf.readInt16LE(j*2))/32768;if(v>m)m=v;}peaks.push(Number(m.toFixed(4)));}resolve(peaks);});
 });
}

function analyzeAudio(sourcePath){return new Promise((resolve,reject)=>{const input=safeSource(sourcePath);const p=spawn('ffmpeg',['-hide_banner','-nostats','-i',input,'-filter_complex','[0:a]ebur128=peak=true:framelog=verbose,astats=metadata=1:reset=1','-f','null','-']);let err='';p.stderr.on('data',b=>err+=(b.toString()));p.on('error',reject);p.on('close',code=>{if(code!==0)return reject(new Error(err.slice(-5000)||'analysis failed'));const peakMatches=[...err.matchAll(/Peak level dB:\s*(-?\d+(?:\.\d+)?)/g)].map(m=>Number(m[1])).filter(Number.isFinite);const rmsMatches=[...err.matchAll(/RMS level dB:\s*(-?\d+(?:\.\d+)?)/g)].map(m=>Number(m[1])).filter(Number.isFinite);const summary=[...err.matchAll(/I:\s*(-?\d+(?:\.\d+)?)\s+LUFS.*?LRA:\s*(\d+(?:\.\d+)?)\s+LU.*?Peak:\s*(-?\d+(?:\.\d+)?)\s+dBFS/g)].at(-1);const integratedLufs=summary?Number(summary[1]):null;const lra=summary?Number(summary[2]):null;const ebuPeak=summary?Number(summary[3]):null;resolve({peakDb:peakMatches.length?Math.max(...peakMatches):-Infinity,rmsDb:rmsMatches.length?Math.max(...rmsMatches):-Infinity,integratedLufs:Number.isFinite(integratedLufs)?integratedLufs:null,lra:Number.isFinite(lra)?lra:null,truePeakDb:Number.isFinite(ebuPeak)?ebuPeak:null});});});}

function tempoFilters(rate){const f=[];let r=Math.max(.25,Math.min(4,Number(rate)||1));while(r>2){f.push('atempo=2');r/=2;}while(r<.5){f.push('atempo=0.5');r*=2;}if(Math.abs(r-1)>.001)f.push(`atempo=${r}`);return f;}
function clipFilters(c){const f=[];if(c.effectsBypass)return [];const tin=Math.max(0,Number(c.trimIn)||0), tout=Number(c.trimOut)||0;if(tout>tin)f.push(`atrim=start=${tin}:end=${tout}`);f.push(...tempoFilters(c.speed||1));if(!c.effectsBypass && Number(c.eqGain||0))f.push(`equalizer=f=1200:t=q:w=1:g=${Number(c.eqGain)}`);const comp=Number(c.compressor||0);if(!c.effectsBypass && comp>0)f.push(`acompressor=threshold=-18dB:ratio=${(1+comp*7).toFixed(2)}:attack=8:release=80:makeup=${(comp*4).toFixed(2)}`);const rev=Number(c.reverb||0);if(!c.effectsBypass && rev>0)f.push(`aecho=0.8:${(0.3+rev*.4).toFixed(2)}:${Math.round(35+rev*90)}:${(0.15+rev*.25).toFixed(2)}`);const lim=Number(c.limiter||0);if(!c.effectsBypass && lim>0)f.push(`alimiter=limit=${(.98-lim*.18).toFixed(2)}:attack=5:release=50`);const gate=Number(c.gate||0);if(!c.effectsBypass && gate>0)f.push(`agate=threshold=${(-55+gate*18).toFixed(1)}dB:ratio=2:attack=10:release=100`);const auto=makeVolumeExpression(c.volumeKeyframes);if(auto)f.push(`volume='${auto}'`);else if(Number(c.volume||1)!==1)f.push(`volume=${Number(c.volume)}`);const pan=Number(c.pan||0);if(Math.abs(pan)>.001)f.push(`pan=stereo|c0=c0*${1-pan}|c1=c1*${1+pan}`);if(Number(c.fadeIn||0)>0)f.push(`afade=t=in:st=0:d=${Number(c.fadeIn)}`);if(Number(c.fadeOut||0)>0&&tout>tin)f.push(`afade=t=out:st=${Math.max(0,(tout-tin)-Number(c.fadeOut))}:d=${Number(c.fadeOut)}`);f.push('aformat=sample_fmts=fltp:sample_rates=48000:channel_layouts=stereo');return f;}
function outputArgs(ext,out){if(ext==='wav')return ['-c:a','pcm_s24le',out];if(ext==='m4a')return ['-c:a','aac','-b:a','256k','-movflags','+faststart',out];return ['-c:a','libmp3lame','-b:a','256k',out];}
async function runJob(j){
 const ext=j.format==='WAV'?'wav':j.format==='M4A'?'m4a':'mp3';j.ext=ext;const out=path.join(outputs,`${j.id}.${ext}`);
 if(j.kind==='mixdown'){
   const allTracks=j.tracks||[]; const busGain=j.busGain||{}; const busPan=j.busPan||{}; const busMute=j.busMute||{}; const masterGain=Number(j.masterGain??1); const masterLimiter=Number(j.masterLimiter??0.15); const targetLufs=Number(j.targetLufs??-14); const targetTruePeak=Number(j.targetTruePeak??-1); const masteringEnabled=j.masteringEnabled!==false;
   const hasSolo=allTracks.some(t=>t.solo);
   const tracks=allTracks.filter(t=>t.clips?.length && !t.muted && (!hasSolo || t.solo));
   const clips=tracks.flatMap(t=>t.clips.map(c=>({...c,trackId:t.id,trackName:t.name,trackBus:t.bus||'Master',trackVolume:t.volume??1,trackPan:t.pan??0,trackDucking:Number(t.ducking??0),trackVolumeKeyframes:t.volumeKeyframes??[],trackPanKeyframes:t.panKeyframes??[]})));
   if(!clips.length)throw new Error('No audible clips to mix');
   const args=['-y']; clips.forEach(c=>args.push('-i',safeSource(c.sourcePath)));
   const fc=[]; const busInputs={Voice:[],Music:[],SFX:[],Master:[]};
   clips.forEach((c,i)=>{
     const chain=clipFilters({...c,volume:Number(c.volume??1)*Number(c.trackVolume??1),pan:(Number(c.pan??0)+Number(c.trackPan??0))/2});
     if((c.trackVolumeKeyframes||[]).length) chain.push(`volume='${makeAutomationExpression(c.trackVolumeKeyframes,Number(c.trackVolume??1))}'`);
     if((c.trackPanKeyframes||[]).length){const tp=makeAutomationExpression(c.trackPanKeyframes,Number(c.trackPan??0));chain.push(`pan=stereo|c0=c0*(1-(${tp}))|c1=c1*(1+(${tp}))`);}
     const delay=Math.max(0,Math.round(Number(c.start||0)*1000));chain.push(`adelay=${delay}|${delay}`);
     const label=`clip${i}`;fc.push(`[${i}:a]${chain.join(',')}[${label}]`);busInputs[c.trackBus]?.push(`[${label}]`)??busInputs.Master.push(`[${label}]`);
   });
   const busLabels=[];
   for(const bus of ['Voice','Music','SFX','Master']){
     const inputs=busInputs[bus]; if(!inputs.length)continue;
     if(busMute[bus]) continue;
     const label=bus.toLowerCase();
     const busFilters=[];
     const g=Number(busGain[bus]??1); const pan=Number(busPan[bus]??0);
     if(g!==1) busFilters.push(`volume=${Math.max(0,Math.min(2,g))}`);
     if(pan!==0) busFilters.push(`pan=stereo|c0=c0*(1-(${Math.max(-1,Math.min(1,pan))}))|c1=c1*(1+(${Math.max(-1,Math.min(1,pan))}))`);
     fc.push(inputs.join('')+`amix=inputs=${inputs.length}:duration=longest:dropout_transition=0:normalize=0`+(busFilters.length?','+busFilters.join(','):'')+`[${label}]`);
     busLabels.push({bus,label});
   }
   const voice=busLabels.find(x=>x.bus==='Voice'); const music=busLabels.find(x=>x.bus==='Music');
   if(voice&&music){
     const duck=Math.max(...tracks.filter(t=>(t.bus||'Master')==='Music').map(t=>Number(t.ducking||0)),0);
     if(duck>0){
       const ratio=(1+duck*9).toFixed(2); const threshold=(0.08-duck*0.05).toFixed(3);
       fc.push(`[${music.label}][${voice.label}]sidechaincompress=threshold=${threshold}:ratio=${ratio}:attack=20:release=300:makeup=1[duckedmusic]`);
       music.label='duckedmusic';
     }
   }
   const finalInputs=busLabels.map(x=>`[${x.label}]`).join('');
   if(!finalInputs)throw new Error('No audio buses available');
   const master=[]; if(masterGain!==1)master.push(`volume=${masterGain}`); if(masteringEnabled){if(masterLimiter>0)master.push(`alimiter=limit=${Math.pow(10,targetTruePeak/20).toFixed(4)}:attack=5:release=80`); if(Number.isFinite(targetLufs))master.push(`loudnorm=I=${targetLufs}:LRA=7:TP=${targetTruePeak}`);}  master.push('aformat=sample_rates=48000:channel_layouts=stereo');
   fc.push(finalInputs+`amix=inputs=${busLabels.length}:duration=longest:dropout_transition=0:normalize=0`+(master.length?','+master.join(','):'')+`[mix]`);
   args.push('-filter_complex',fc.join(';'),'-map','[mix]','-map_metadata','-1',...outputArgs(ext,out));
   await run('ffmpeg',args,j.id);j.downloadUrl=`/outputs/${j.id}.${ext}`;return;
 }
 const filters=[...(presets[j.preset]||presets.Normalize)];filters.push(...clipFilters(j));const args=['-y','-i',safeSource(j.sourcePath),'-af',filters.join(','),'-map_metadata','-1',...outputArgs(ext,out)];await run('ffmpeg',args,j.id);j.downloadUrl=`/outputs/${j.id}.${ext}`;
}
app.get('/health',(_,res)=>res.json({ok:true,service:'CreatorOS V52 Pro Audio Service',queueDepth:queue.length,activeJob:active?.id||null,ffmpeg:'required'}));
app.post('/analyze',async(req,res)=>{try{const result=await analyzeAudio(req.body?.sourcePath);res.json(result);}catch(e){res.status(400).json({error:e.message});}});

app.post('/preflight',async(req,res)=>{try{const sourcePath=req.body?.sourcePath;const targetLufs=Number(req.body?.targetLufs??-14);const targetTruePeak=Number(req.body?.targetTruePeak??-1);const a=await analyzeAudio(sourcePath);const lufsOk=a.integratedLufs!=null&&Math.abs(a.integratedLufs-targetLufs)<=1.0;const tpOk=a.truePeakDb!=null&&a.truePeakDb<=targetTruePeak+0.1;const pass=lufsOk&&tpOk;const message=pass?'Loudness and peak targets are within tolerance':`LUFS ${a.integratedLufs??'n/a'} vs ${targetLufs}; Peak ${a.truePeakDb??'n/a'} dBTP vs ${targetTruePeak}`;res.json({pass,message,analysis:a,target:{lufs:targetLufs,truePeak:targetTruePeak},checks:{lufs:lufsOk,truePeak:tpOk}});}catch(e){res.status(400).json({error:e.message});}});
app.post('/waveform',async(req,res)=>{try{const peaks=await waveform(req.body?.sourcePath,req.body?.samples||240);res.json({peaks});}catch(e){res.status(400).json({error:e.message});}});
app.post('/upload',upload.single('file'),(req,res)=>{if(!req.file)return res.status(400).json({error:'file required'});const ext=path.extname(req.file.originalname||'audio.wav').toLowerCase()||'.wav';const dest=path.join(uploads,`${crypto.randomUUID()}${ext}`);fs.renameSync(req.file.path,dest);res.status(201).json({sourcePath:dest,filename:req.file.originalname||path.basename(dest),size:req.file.size});});
app.post('/mixdown',(req,res)=>{const {tracks=[],format='WAV'}=req.body||{};if(!Array.isArray(tracks)||!tracks.length)return res.status(400).json({error:'tracks required'});if(queue.length>=4)return res.status(429).json({error:'Audio queue full'});const id=crypto.randomUUID();const j={id,status:'queued',kind:'mixdown',tracks,format,busGain:req.body.busGain||{},busPan:req.body.busPan||{},busMute:req.body.busMute||{},masterGain:Number(req.body.masterGain??1),masterLimiter:Number(req.body.masterLimiter??.15),targetLufs:Number(req.body.targetLufs??-14),targetTruePeak:Number(req.body.targetTruePeak??-1),masteringEnabled:req.body.masteringEnabled!==false,createdAt:Date.now(),updatedAt:Date.now()};jobs.set(id,j);res.status(202).json({id,status:'queued',queuePosition:queue.length+1});enqueue(j);});
app.get('/jobs/:id',(req,res)=>{const j=jobs.get(req.params.id);if(!j)return res.status(404).json({error:'not found'});res.json({id:j.id,status:j.status,output:j.output||null,downloadUrl:j.downloadUrl||j.output||null,error:j.error||null,queuePosition:j.status==='queued'?queue.indexOf(j)+1:0});});
app.delete('/jobs/:id',(req,res)=>{const j=jobs.get(req.params.id);if(!j)return res.status(404).json({error:'not found'});if(j.status==='queued'){const i=queue.indexOf(j);if(i>=0)queue.splice(i,1);j.status='cancelled';return res.json({ok:true,status:'cancelled'});}if(j.status==='processing'){j.status='cancelled';processes.get(j.id)?.kill('SIGTERM');return res.json({ok:true,status:'cancelled'});}res.json({ok:true,status:j.status});});
app.listen(process.env.AUDIO_PORT||8091,()=>console.log(`CreatorOS V52 audio service on :${process.env.AUDIO_PORT||8091}`));
