import express from 'express';
import multer from 'multer';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import {spawn} from 'node:child_process';

const app=express();
const root=path.resolve('./data');
fs.mkdirSync(path.join(root,'uploads'),{recursive:true});
fs.mkdirSync(path.join(root,'outputs'),{recursive:true});
const upload=multer({dest:path.join(root,'uploads'), limits:{fileSize:2*1024*1024*1024}});
app.use(express.json({limit:'20mb'}));
app.use((req,res,next)=>{res.setHeader('Access-Control-Allow-Origin','*');res.setHeader('Access-Control-Allow-Headers','Content-Type');res.setHeader('Access-Control-Allow-Methods','GET,POST,DELETE,OPTIONS');if(req.method==='OPTIONS')return res.sendStatus(204);next();});
app.use('/outputs',express.static(path.join(root,'outputs')));
const jobs=new Map();
const processes=new Map();
const queue=[];
const MAX_QUEUE=4;
let activeJob=null;
function enqueue(job){queue.push(job);pump();}
async function pump(){if(activeJob||queue.length===0)return;activeJob=queue.shift();activeJob.status='processing';activeJob.updatedAt=Date.now();try{await render(activeJob);activeJob.updatedAt=Date.now();}catch(e){if(activeJob.status!=='cancelled'){activeJob.status='error';activeJob.error=e.message;activeJob.updatedAt=Date.now();}}finally{activeJob=null;pump();}}
app.get('/health',(_,res)=>res.json({ok:true,service:'CreatorOS V40 Video Render Service',queueDepth:queue.length,activeJob:activeJob?.id||null,ffmpeg:'required',time:new Date().toISOString()}));
app.post('/upload',upload.single('media'),(req,res)=>{if(!req.file)return res.status(400).json({error:'media required'});res.json({sourcePath:req.file.path,originalName:req.file.originalname,size:req.file.size});});

const us=n=>Number(n||0)/1e6;
const sec=c=>Math.max(0,us(c?.startUs));
const dur=c=>Math.max(.01,us(c?.trimOutUs)-us(c?.trimInUs));
const esc=s=>String(s??'').replaceAll('\\','\\\\').replaceAll(':','\\:').replaceAll("'","\\'").replaceAll('[','\\[').replaceAll(']','\\]');
function atempoChain(speed){let s=Number(speed||1), parts=[]; while(s>2){parts.push('atempo=2');s/=2;} while(s<.5){parts.push('atempo=0.5');s/=0.5;} if(Math.abs(s-1)>0.001)parts.push(`atempo=${s.toFixed(6)}`); return parts;}
function run(cmd,args,id){return new Promise((resolve,reject)=>{const p=spawn(cmd,args);processes.set(id,p);let err='';p.stderr.on('data',b=>{const chunk=b.toString();err=(err+chunk).slice(-12000);const m=chunk.match(/time=(\d+):(\d+):(\d+\.?\d*)/g);if(m){const z=m.at(-1).match(/time=(\d+):(\d+):(\d+\.?\d*)/);jobs.get(id).time=+z[1]*3600 + +z[2]*60 + +z[3];}});p.on('error',e=>{processes.delete(id);reject(e);});p.on('close',code=>{processes.delete(id);if(jobs.get(id)?.status==='cancelled')return reject(new Error('cancelled'));code===0?resolve():reject(new Error(err.slice(-5000)));});});}
function flat(p,kind){return (p.tracks||[]).filter(t=>t.kind===kind).flatMap(t=>(t.clips||[]).map(c=>({...c,trackKind:kind}))).filter(c=>c.sourcePath);}
function projectDuration(p){let m=1;for(const t of p.tracks||[])for(const c of t.clips||[])m=Math.max(m,sec(c)+dur(c)/Math.max(.25,Number(c.speed||1)));return m+.25;}
function buildArgs(job){
 const p=job.project||{}, videos=flat(p,'video'), audios=flat(p,'audio'), overlays=flat(p,'overlay'), texts=(p.tracks||[]).filter(t=>t.kind==='text').flatMap(t=>t.clips||[]);
 if(!videos.length)throw new Error('No uploaded video clips. Import a video first.');
 const exportCfg=p.export||{}; const res=String(exportCfg.resolution||'1080p'); const [W,H]=res==='4K'?[3840,2160]:res==='720p'?[1280,720]:[1920,1080]; const FPS=Math.max(1,Math.min(120,Number(exportCfg.fps||30))); const quality=String(exportCfg.quality||'High'); const CRF=quality==='Ultra'?16:quality==='Standard'?24:20; const D=projectDuration(p),inputs=[],vf=[],af=[]; job.duration=D;let ii=0;
 // Black/transparent-free compositor canvas. Every video clip is placed at its timeline start.
 const base=`color=c=black:s=${W}x${H}:d=${D}:r=${FPS}[base0]`;vf.push(base);let current='base0';let vi=0;
 for(const c of videos){const idx=ii++;inputs.push('-i',c.sourcePath);const st=us(c.trimInUs), du=dur(c), start=sec(c), speed=Number(c.speed||1);let label=`v${vi++}`;let f=`[${idx}:v]trim=start=${st}:duration=${du},setpts=PTS-STARTPTS`;if(speed!==1)f+=`,setpts=${(1/speed).toFixed(6)}*PTS`;f+=`,scale=iw*${Number(c.width||1).toFixed(5)}:ih*${Number(c.height||1).toFixed(5)}:force_original_aspect_ratio=decrease,pad=iw:ih:(ow-iw)/2:(oh-ih)/2,format=rgba`;if(Number(c.brightness||0)!==0 || Number(c.contrast||1)!==1 || Number(c.saturation||1)!==1)f+=`,eq=brightness=${Number(c.brightness||0).toFixed(4)}:contrast=${Number(c.contrast||1).toFixed(4)}:saturation=${Number(c.saturation||1).toFixed(4)}`;if(Number(c.rotation||0)!==0)f+=`,rotate=${(Number(c.rotation)*Math.PI/180).toFixed(6)}:fillcolor=black`;if(Number(c.opacity||1)<.999)f+=`,colorchannelmixer=aa=${Number(c.opacity).toFixed(4)}`;
   const clipDur=du/Math.max(.25,speed);
   if(c.transitionIn==='fade') f+=`,fade=t=in:st=0:d=${Math.min(2,Math.max(.05,Number(c.transitionInDuration??.35))).toFixed(3)}:alpha=1`;
   if(c.transitionOut==='fade') f+=`,fade=t=out:st=${Math.max(0,clipDur-Math.min(2,Math.max(.05,Number(c.transitionOutDuration??.35)))).toFixed(3)}:d=${Math.min(2,Math.max(.05,Number(c.transitionOutDuration??.35))).toFixed(3)}:alpha=1`;
   f+=`[${label}]`;vf.push(f);
   const out=`comp${vi}`;const x=`(W-w)*${Number(c.x||0).toFixed(5)}`;const y=`(H-h)*${Number(c.y||0).toFixed(5)}`;const trans=c.transitionIn==='fade'&&start>0?`,fade=t=in:st=0:d=0.35:alpha=1`:'';vf.push(`[${current}][${label}]overlay=x=${x}:y=${y}:enable='between(t,${start},${start+du/Math.max(.25,speed)})':eof_action=pass${trans}[${out}]`);current=out;
 }
 // Overlay clips: images/video placed above main composite.
 for(const c of overlays){const idx=ii++;inputs.push('-i',c.sourcePath);const st=us(c.trimInUs),du=dur(c),start=sec(c),speed=Number(c.speed||1),label=`ov${idx}`;let f=`[${idx}:v]trim=start=${st}:duration=${du},setpts=PTS-STARTPTS`;if(speed!==1)f+=`,setpts=${(1/speed).toFixed(6)}*PTS`;f+=`,scale=iw*${Number(c.width||.35).toFixed(5)}:ih*${Number(c.height||.35).toFixed(5)}:force_original_aspect_ratio=decrease,format=rgba`;f+=`[${label}]`;vf.push(f);const out=`compov${idx}`;vf.push(`[${current}][${label}]overlay=x=(W-w)*${Number(c.x||.5).toFixed(5)}:y=(H-h)*${Number(c.y||.5).toFixed(5)}:enable='between(t,${start},${start+du/Math.max(.25,speed)})':eof_action=pass[${out}]`);current=out;}
 // Captions/text.
 let ti=0;for(const c of texts){const start=sec(c),end=start+dur(c)/Math.max(.25,Number(c.speed||1)),txt=esc(c.text||c.name||'Text'),out=`text${ti++}`;vf.push(`[${current}]drawtext=text='${txt}':x=(w-text_w)/2:y=h-text_h-60:fontsize=${Number(c.fontSize||48)}:fontcolor=white:borderw=2:bordercolor=black:enable='between(t,${start},${end})'[${out}]`);current=out;}
 const audioLabels=[];for(const c of audios){const idx=ii++;inputs.push('-i',c.sourcePath);const st=us(c.trimInUs),du=dur(c),delay=Math.round(sec(c)*1000),label=`aud${idx}`;let f=`[${idx}:a]atrim=start=${st}:duration=${du},asetpts=PTS-STARTPTS`;f+=`,`+atempoChain(Number(c.speed||1)).join(',');if(delay)f+=`,adelay=${delay}|${delay}`;if(c.muted)f+=`,volume=0`; else if(Number(c.volume||1)!==1)f+=`,volume=${Math.max(0,Math.min(2,Number(c.volume||1))).toFixed(4)}`;f+=`[${label}]`;af.push(f);audioLabels.push(label);}
 // Optional linked video audio is preserved as a separate source for the same timeline start.
 for(const c of videos){const idx=ii++;inputs.push('-i',c.sourcePath);const st=us(c.trimInUs),du=dur(c),delay=Math.round(sec(c)*1000),label=`va${idx}`;let f=`[${idx}:a]atrim=start=${st}:duration=${du},asetpts=PTS-STARTPTS`;f+=`,`+atempoChain(Number(c.speed||1)).join(',');if(delay)f+=`,adelay=${delay}|${delay}`;if(c.muted)f+=`,volume=0`; else if(Number(c.volume||1)!==1)f+=`,volume=${Math.max(0,Math.min(2,Number(c.volume||1))).toFixed(4)}`;f+=`[${label}]`;af.push(f);audioLabels.push(label);}
 let aout=null;if(audioLabels.length){af.push(audioLabels.map(x=>`[${x}]`).join('')+`amix=inputs=${audioLabels.length}:duration=longest:dropout_transition=0,aresample=async=1:first_pts=0[aout]`);aout='aout';}
 const final=path.join(root,'outputs',`${job.id}.mp4`);const filter=[...vf,...af].join(';');const args=['-y',...inputs,'-filter_complex',filter,'-map',`[${current}]`];if(aout)args.push('-map',`[${aout}]`);else args.push('-an');args.push('-t',D.toFixed(3),'-r',String(FPS),'-c:v','libx264','-preset',quality==='Ultra'?'medium':'veryfast','-crf',String(CRF),'-pix_fmt','yuv420p');if(aout)args.push('-c:a','aac','-b:a','192k');args.push('-movflags','+faststart','-map_metadata','-1','-threads','0',final);return{args,final};
}
async function render(job){const {args}=buildArgs(job);await run('ffmpeg',args,job.id);job.output=`/outputs/${job.id}.mp4`;job.status='done';}
function validateProject(p){
 const errors=[], warnings=[], ids=new Set(); const tracks=p?.tracks||[]; const allowedRes=new Set(['720p','1080p','4K']), allowedQ=new Set(['Standard','High','Ultra']);
 const ex=p?.export||{}; if(!allowedRes.has(String(ex.resolution||'1080p')))errors.push('Unsupported resolution'); if(![24,30,60].includes(Number(ex.fps||30)))errors.push('FPS must be 24, 30 or 60'); if(!allowedQ.has(String(ex.quality||'High')))errors.push('Unsupported quality');
 let videos=0,clips=0; for(const t of tracks){for(const c of (t.clips||[])){clips++; if(ids.has(c.id))errors.push(`Duplicate clip id: ${c.id}`); ids.add(c.id); const src=Number(c.sourceDurationUs||0),tin=Number(c.trimInUs||0),tout=Number(c.trimOutUs||0),speed=Number(c.speed||1); if(src<=0||tin<0||tout<=tin||tout>src)errors.push(`${c.name||c.id}: invalid trim range`); if(speed<.25||speed>4)errors.push(`${c.name||c.id}: invalid speed`); if(c.kind==='video'){videos++; if(!c.sourcePath)errors.push(`${c.name||c.id}: missing sourcePath`);}}}
 if(videos===0)errors.push('No video clips'); if(clips>300)warnings.push('Large project: over 300 clips'); return {ok:errors.length===0,errors,warnings};
}
app.post('/preflight',(req,res)=>{const result=validateProject(req.body||{});res.status(result.ok?200:422).json(result);});
app.post('/render',(req,res)=>{const check=validateProject(req.body||{});if(!check.ok)return res.status(422).json(check);if(queue.length>=MAX_QUEUE)return res.status(429).json({error:'Render queue is full. Try again shortly.',queueDepth:queue.length});const id=crypto.randomUUID();const job={id,status:'queued',project:req.body,createdAt:Date.now(),updatedAt:Date.now()};jobs.set(id,job);res.status(202).json({id,status:'queued',queuePosition:queue.length+1});enqueue(job);});
app.get('/jobs/:id',(req,res)=>{const j=jobs.get(req.params.id);if(!j)return res.status(404).json({error:'not found'});const progress=j.duration?Math.max(0,Math.min(0.999,(j.time||0)/j.duration)):0;const queuePosition=j.status==='queued'?queue.indexOf(j)+1:0;res.json({id:j.id,status:j.status,output:j.output||null,error:j.error||null,time:j.time||0,duration:j.duration||0,progress:j.status==='done'?1:progress,queuePosition,createdAt:j.createdAt,updatedAt:j.updatedAt});});
app.delete('/jobs/:id',(req,res)=>{const j=jobs.get(req.params.id);if(!j)return res.status(404).json({error:'not found'});if(j.status==='done'||j.status==='error'||j.status==='cancelled')return res.json({ok:true,status:j.status});if(j.status==='queued'){const i=queue.indexOf(j);if(i>=0)queue.splice(i,1);j.status='cancelled';j.updatedAt=Date.now();return res.json({ok:true,status:'cancelled'});}j.status='cancelled';j.updatedAt=Date.now();const p=processes.get(j.id);if(p) p.kill('SIGTERM');res.json({ok:true,status:'cancelled'});});
process.on('SIGINT',()=>{for(const p of processes.values())p.kill('SIGTERM');process.exit(0);});
app.listen(process.env.PORT||8090,()=>console.log(`CreatorOS V35 render service on :${process.env.PORT||8090}`));
