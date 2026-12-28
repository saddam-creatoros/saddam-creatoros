import express from 'express';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { spawn } from 'node:child_process';

const app = express();
app.use(express.json({limit:'2mb'}));
app.use((req,res,next)=>{res.setHeader('Access-Control-Allow-Origin','*');res.setHeader('Access-Control-Allow-Headers','Content-Type,Authorization');res.setHeader('Access-Control-Allow-Methods','GET,POST,PUT,OPTIONS');if(req.method==='OPTIONS')return res.sendStatus(204);next();});
const PORT=Number(process.env.MVP_PORT||8095);
const ROOT=process.env.MVP_DATA_DIR||path.join(process.cwd(),'data-mvp');
const USERS=path.join(ROOT,'users.json');
const SESSIONS=path.join(ROOT,'sessions.json');
const ASSETS=path.join(ROOT,'assets');
const JOBS=path.join(ROOT,'ai-jobs.json');
const PROJECTS=path.join(ROOT,'projects.json');
for(const p of [ROOT,ASSETS]) fs.mkdirSync(p,{recursive:true});
for(const [file,initial] of [[USERS,{}],[SESSIONS,{}],[JOBS,{}],[PROJECTS,{}]]) if(!fs.existsSync(file)) fs.writeFileSync(file,JSON.stringify(initial,null,2));
const read=j=>JSON.parse(fs.readFileSync(j,'utf8')); const write=(f,v)=>fs.writeFileSync(f,JSON.stringify(v,null,2));
const b64=s=>Buffer.from(s).toString('base64url');
const sign=(body)=>b64(body)+'.'+crypto.createHmac('sha256',process.env.CREATOROS_JWT_SECRET||'dev-only-change-me').update(b64(body)).digest('base64url');
const tokenFor=(u)=>sign(JSON.stringify({sub:u.id,email:u.email,role:u.role,iat:Date.now(),exp:Date.now()+1000*60*60*24*7}));
function auth(req,res,next){const h=req.headers.authorization||'';if(!h.startsWith('Bearer '))return res.status(401).json({error:'AUTH_REQUIRED'});const t=h.slice(7),[p,s]=t.split('.');try{const expected=crypto.createHmac('sha256',process.env.CREATOROS_JWT_SECRET||'dev-only-change-me').update(p).digest('base64url');if(!s||!crypto.timingSafeEqual(Buffer.from(s),Buffer.from(expected)))throw 0;const payload=JSON.parse(Buffer.from(p,'base64url').toString());if(!payload.exp||Date.now()>payload.exp)throw 0;req.user=payload;next();}catch{return res.status(401).json({error:'INVALID_TOKEN'});}}
function hashPassword(password,salt=crypto.randomBytes(16).toString('hex')){const hash=crypto.scryptSync(password,salt,64).toString('hex');return {salt,hash};}
function verifyPassword(password,record){const h=crypto.scryptSync(password,record.salt,64).toString('hex');return crypto.timingSafeEqual(Buffer.from(h,'hex'),Buffer.from(record.hash,'hex'));}

app.get('/health',(req,res)=>res.json({ok:true,service:'creatoros-mvp',version:'59',features:['auth','storage','ai-jobs','billing-entitlements']}));
app.post('/auth/register',(req,res)=>{const {email,password,name}=req.body||{};if(!email||!password||password.length<8)return res.status(400).json({error:'EMAIL_AND_8_CHAR_PASSWORD_REQUIRED'});const users=read(USERS);const key=email.trim().toLowerCase();if(users[key])return res.status(409).json({error:'EMAIL_EXISTS'});const u={id:crypto.randomUUID(),email:key,name:name||key.split('@')[0],role:'owner',plan:'free',createdAt:new Date().toISOString(),...hashPassword(password)};users[key]=u;write(USERS,users);res.status(201).json({user:{id:u.id,email:u.email,name:u.name,role:u.role,plan:u.plan},token:tokenFor(u)});});
app.post('/auth/login',(req,res)=>{const {email,password}=req.body||{};const u=read(USERS)[String(email||'').trim().toLowerCase()];if(!u||!verifyPassword(String(password||''),u))return res.status(401).json({error:'INVALID_CREDENTIALS'});res.json({user:{id:u.id,email:u.email,name:u.name,role:u.role,plan:u.plan},token:tokenFor(u)});});
app.get('/auth/me',auth,(req,res)=>{const users=read(USERS);const u=Object.values(users).find(x=>x.id===req.user.sub);if(!u)return res.status(404).json({error:'USER_NOT_FOUND'});res.json({id:u.id,email:u.email,name:u.name,role:u.role,plan:u.plan});});

app.get('/projects',auth,(req,res)=>{const projects=Object.values(read(PROJECTS)).filter(p=>p.ownerId===req.user.sub);res.json({projects});});
app.post('/projects',auth,(req,res)=>{const {name='Untitled Project',type='video',data={}}=req.body||{};const id=crypto.randomUUID();const projects=read(PROJECTS);projects[id]={id,ownerId:req.user.sub,name:String(name).slice(0,120),type,data,version:1,createdAt:new Date().toISOString(),updatedAt:new Date().toISOString()};write(PROJECTS,projects);res.status(201).json(projects[id]);});
app.get('/projects/:id',auth,(req,res)=>{const p=read(PROJECTS)[req.params.id];if(!p||p.ownerId!==req.user.sub)return res.status(404).json({error:'PROJECT_NOT_FOUND'});res.json(p);});
app.put('/projects/:id',auth,(req,res)=>{const projects=read(PROJECTS);const p=projects[req.params.id];if(!p||p.ownerId!==req.user.sub)return res.status(404).json({error:'PROJECT_NOT_FOUND'});const expected=Number(req.headers['if-match']||0);if(expected&&expected!==p.version)return res.status(409).json({error:'PROJECT_CONFLICT',serverVersion:p.version,project:p});const {name,type,data}=req.body||{};if(name!==undefined)p.name=String(name).slice(0,120);if(type!==undefined)p.type=type;if(data!==undefined)p.data=data;p.version++;p.updatedAt=new Date().toISOString();write(PROJECTS,projects);res.json(p);});
app.delete('/projects/:id',auth,(req,res)=>{const projects=read(PROJECTS);const p=projects[req.params.id];if(!p||p.ownerId!==req.user.sub)return res.status(404).json({error:'PROJECT_NOT_FOUND'});delete projects[req.params.id];write(PROJECTS,projects);res.sendStatus(204);});

app.post('/storage/assets',auth,(req,res)=>{const {name,base64,mimeType='application/octet-stream'}=req.body||{};if(!name||!base64)return res.status(400).json({error:'NAME_AND_BASE64_REQUIRED'});const id=crypto.randomUUID();const safe=path.basename(name).replace(/[^a-zA-Z0-9._-]/g,'_');const file=path.join(ASSETS,`${id}-${safe}`);fs.writeFileSync(file,Buffer.from(base64,'base64'));const sessions=read(SESSIONS);sessions[id]={id,userId:req.user.sub,name:safe,mimeType,size:fs.statSync(file).size,path:file,createdAt:new Date().toISOString()};write(SESSIONS,sessions);res.status(201).json({id,name:safe,mimeType,size:sessions[id].size,downloadPath:`/storage/assets/${id}`});});
app.get('/storage/assets/:id',auth,(req,res)=>{const s=read(SESSIONS)[req.params.id];if(!s||s.userId!==req.user.sub)return res.status(404).end();res.setHeader('Content-Type',s.mimeType);fs.createReadStream(s.path).pipe(res);});
app.get('/storage/assets',auth,(req,res)=>{const all=Object.values(read(SESSIONS)).filter(x=>x.userId===req.user.sub);res.json({assets:all.map(({path,...x})=>x)});});

app.post('/ai/jobs',auth,(req,res)=>{const {assetId,inputPath,operation='enhance',outputName='creatoros-ai-output.mp4',preset='hd'}=req.body||{};let resolved=inputPath;if(assetId){const asset=read(SESSIONS)[assetId];if(!asset||asset.userId!==req.user.sub)return res.status(404).json({error:'ASSET_NOT_FOUND'});resolved=asset.path;}if(!resolved)return res.status(400).json({error:'INPUT_PATH_REQUIRED'});if(!fs.existsSync(resolved))return res.status(404).json({error:'INPUT_NOT_FOUND'});const id=crypto.randomUUID();const out=path.join(ROOT,`${id}-${path.basename(outputName)}`);const jobs=read(JOBS);jobs[id]={id,userId:req.user.sub,operation,preset,status:'queued',progress:0,inputPath:resolved,assetId:assetId||null,outputPath:out,createdAt:new Date().toISOString()};write(JOBS,jobs);runAi(id);res.status(202).json({id,status:'queued'});});
function runAi(id){const jobs=read(JOBS);const j=jobs[id];if(!j)return;j.status='processing';j.progress=5;write(JOBS,jobs);let vf='';if(j.operation==='enhance')vf='hqdn3d=1.2:1.2:6:6,eq=contrast=1.08:brightness=0.02:saturation=1.08,unsharp=5:5:0.45:5:5:0';else if(j.operation==='denoise')vf='hqdn3d=2:1.5:6:6';else if(j.operation==='color')vf='eq=contrast=1.08:brightness=0.02:saturation=1.12';else if(j.operation==='sharpen')vf='unsharp=5:5:0.7:5:5:0';else vf='null';const args=['-y','-i',j.inputPath,'-vf',vf,'-c:v','libx264','-preset',j.preset==='ultra'?'medium':'veryfast','-crf',j.preset==='ultra'?'18':'21','-c:a','aac','-b:a','192k',j.outputPath];const p=spawn('ffmpeg',args,{stdio:['ignore','ignore','pipe']});p.stderr.on('data',d=>{const m=d.toString().match(/time=(\d+):(\d+):(\d+\.\d+)/);if(m){j.progress=Math.min(95,Math.max(j.progress,Math.round((Number(m[1])*3600+Number(m[2])*60+Number(m[3]))%100)));write(JOBS,jobs);}});p.on('close',code=>{const all=read(JOBS);const x=all[id];if(code===0){x.status='completed';x.progress=100;x.downloadPath=x.outputPath;}else{x.status='failed';x.error=`FFmpeg exited with ${code}`;}x.finishedAt=new Date().toISOString();write(JOBS,all);});}
app.get('/ai/jobs/:id',auth,(req,res)=>{const j=read(JOBS)[req.params.id];if(!j||j.userId!==req.user.sub)return res.status(404).json({error:'JOB_NOT_FOUND'});const {outputPath,...safe}=j;res.json(safe);});

app.get('/billing/entitlement',auth,(req,res)=>{const u=Object.values(read(USERS)).find(x=>x.id===req.user.sub);res.json({plan:u?.plan||'free',active:true,features:u?.plan==='pro'?['4k','ai-unlimited','premium-assets']:['720p','basic-ai','free-assets']});});
app.post('/billing/checkout-session',auth,(req,res)=>{const {plan='pro'}=req.body||{};if(!['pro'].includes(plan))return res.status(400).json({error:'PLAN_NOT_AVAILABLE'});const id=`demo_${crypto.randomUUID()}`;res.status(201).json({provider:'adapter',mode:'test',checkoutId:id,plan,amount:9.99,currency:'USD',message:'Connect Stripe/Flutterwave/Airtel Money provider before production billing.'});});
app.listen(PORT,()=>console.log(`CreatorOS MVP server listening on ${PORT}`));
