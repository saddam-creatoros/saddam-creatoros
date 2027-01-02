import express from 'express';
import crypto from 'node:crypto';
import { readFileSync, createWriteStream } from 'node:fs';
import { promises as fs } from 'node:fs';
import { spawn } from 'node:child_process';
import { pipeline } from 'node:stream/promises';
import { Pool } from 'pg';
import { S3Client, PutObjectCommand, GetObjectCommand, HeadObjectCommand, HeadBucketCommand, DeleteObjectCommand } from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import Stripe from 'stripe';

const app = express();
// Production web frontend is served by the same Node service to remove the Flutter Web build dependency.
app.use(express.static('/app/web', { index: 'index.html' }));
const PORT = Number(process.env.PRODUCTION_PORT || 8096);
const MAX_UPLOAD_BYTES = Number(process.env.MAX_UPLOAD_BYTES || 5 * 1024 * 1024 * 1024);
const PRESIGN_TTL = Math.min(Number(process.env.S3_PRESIGN_TTL_SECONDS || 900), 3600);
const DOWNLOAD_TTL = Math.min(Number(process.env.S3_DOWNLOAD_TTL_SECONDS || 900), 3600);
const jwtSecret = process.env.CREATOROS_JWT_SECRET;
const ownerEmail = 'saddammaridadi8@gmail.com';
if (!process.env.PGHOST) console.warn('PGHOST is not set.');
if (!process.env.PGDATABASE) console.warn('PGDATABASE is not set.');
if (!process.env.PGUSER) console.warn('PGUSER is not set.');

const pool = new Pool({
  host: process.env.PGHOST,
  port: Number(process.env.PGPORT || 5432),
  database: process.env.PGDATABASE,
  user: process.env.PGUSER,
  password: process.env.PGPASSWORD,
  ssl: { rejectUnauthorized: false }
});

const s3 = process.env.S3_BUCKET ? new S3Client({
  region: process.env.S3_REGION || 'auto', endpoint: process.env.S3_ENDPOINT || undefined,
  forcePathStyle: process.env.S3_FORCE_PATH_STYLE === 'true',
  credentials: process.env.S3_ACCESS_KEY_ID ? { accessKeyId: process.env.S3_ACCESS_KEY_ID, secretAccessKey: process.env.S3_SECRET_ACCESS_KEY } : undefined,
}) : null;
const stripe = process.env.STRIPE_SECRET_KEY ? new Stripe(process.env.STRIPE_SECRET_KEY) : null;

app.disable('x-powered-by');
app.set('trust proxy', 1);
app.use((req,res,next)=>{res.setHeader('Access-Control-Allow-Origin',process.env.CORS_ORIGIN||'*');res.setHeader('Access-Control-Allow-Headers','Content-Type,Authorization,If-Match,Idempotency-Key');res.setHeader('Access-Control-Allow-Methods','GET,POST,PUT,DELETE,OPTIONS');if(req.method==='OPTIONS')return res.sendStatus(204);next();});
// Stripe signature verification must receive the raw request body before JSON parsing.
app.post('/billing/webhook', express.raw({type:'application/json', limit:'2mb'}), async (req,res)=>{
  if(!stripe || !process.env.STRIPE_WEBHOOK_SECRET || !pool) return res.status(503).json({error:'WEBHOOK_NOT_CONFIGURED'});
  try {
    const event = stripe.webhooks.constructEvent(req.body, req.headers['stripe-signature'], process.env.STRIPE_WEBHOOK_SECRET);
    const inserted = await pool.query('insert into stripe_events(id,type) values($1,$2) on conflict (id) do nothing returning id',[event.id,event.type]);
    if (!inserted.rowCount) return res.json({received:true,duplicate:true});
    const obj = event.data.object;
    if (event.type === 'checkout.session.completed') {
      const userId = obj.client_reference_id || obj.metadata?.userId;
      if (userId) await pool.query("update users set plan='pro',stripe_customer_id=$1,stripe_subscription_id=$2,updated_at=now() where id=$3",[obj.customer||null,obj.subscription||null,userId]);
    } else if (event.type === 'customer.subscription.deleted') {
      const userId = obj.metadata?.userId;
      if (userId) await pool.query("update users set plan='free',stripe_subscription_id=null,updated_at=now() where id=$1",[userId]);
      else if (obj.id) await pool.query("update users set plan='free',stripe_subscription_id=null,updated_at=now() where stripe_subscription_id=$1",[obj.id]);
    } else if (event.type === 'customer.subscription.updated') {
      const active = ['active','trialing','past_due'].includes(obj.status);
      await pool.query("update users set plan=$1,updated_at=now() where stripe_subscription_id=$2",[active?'pro':'free',obj.id]);
    }
    res.json({received:true});
  } catch(e) { console.error('stripe webhook',e); res.status(400).json({error:'INVALID_WEBHOOK'}); }
});
app.use(express.json({limit:'10mb'}));

const b64=s=>Buffer.from(s).toString('base64url');
function makeToken(u){const body=b64(JSON.stringify({sub:u.id,email:u.email,role:u.role,iat:Date.now(),exp:Date.now()+7*86400000}));return body+'.'+crypto.createHmac('sha256',jwtSecret||'dev-only').update(body).digest('base64url');}
function auth(req,res,next){const h=req.headers.authorization||'';if(!h.startsWith('Bearer '))return res.status(401).json({error:'AUTH_REQUIRED'});const [p,s]=h.slice(7).split('.');try{const expected=crypto.createHmac('sha256',jwtSecret||'dev-only').update(p).digest('base64url');if(!s||s.length!==expected.length||!crypto.timingSafeEqual(Buffer.from(s),Buffer.from(expected)))throw Error();const x=JSON.parse(Buffer.from(p,'base64url').toString());if(x.exp<Date.now())throw Error();req.user=x;next();}catch{return res.status(401).json({error:'INVALID_TOKEN'});}}
const requireDb=(req,res,next)=>pool?next():res.status(503).json({error:'DATABASE_NOT_CONFIGURED'});
const requireStorage=(req,res,next)=>s3?next():res.status(503).json({error:'OBJECT_STORAGE_NOT_CONFIGURED'});
function safeName(name){return String(name||'file').slice(0,180).replace(/[^a-zA-Z0-9._-]/g,'_')}
function validateUpload({name,mimeType,size}){if(!name)return 'NAME_REQUIRED';if(!mimeType||mimeType.length>180)return 'INVALID_MIME_TYPE';const n=Number(size);if(!Number.isFinite(n)||n<1)return 'INVALID_SIZE';if(n>MAX_UPLOAD_BYTES)return 'FILE_TOO_LARGE';return null;}

app.get('/health',async(req,res)=>res.json({ok:true,service:'creatoros-production',version:'67',database:Boolean(pool),objectStorage:Boolean(s3),payments:Boolean(stripe)}));
app.get('/ready', async (req,res)=>{
  const checks = {
    database: { configured: Boolean(pool), ok: false },
    objectStorage: { configured: Boolean(s3), ok: false }
  };

  if (!pool) {
    checks.database.error = 'DATABASE_NOT_CONFIGURED';
  } else {
    try {
      await pool.query('select 1');
      checks.database.ok = true;
    } catch (error) {
      checks.database.detail = error.code || error.message;
    }
  }

  if (s3) {
    checks.objectStorage.ok = true;
  } else {
    checks.objectStorage.error = 'OBJECT_STORAGE_NOT_CONFIGURED';
  }

  const ready = checks.database.ok && checks.objectStorage.ok;

  return res.status(ready ? 200 : 503).json({
    ready,
    service: 'creatoros-production',
    version: '67',
    checks
  });
});

app.post('/auth/register',requireDb,async(req,res)=>{try{const {email,password,name}=req.body||{};if(!email||!password||password.length<8)return res.status(400).json({error:'EMAIL_AND_8_CHAR_PASSWORD_REQUIRED'});const key=String(email).trim().toLowerCase();const existing=await pool.query('select id from users where email=$1',[key]);if(existing.rowCount)return res.status(409).json({error:'EMAIL_EXISTS'});const salt=crypto.randomBytes(16).toString('hex');const hash=crypto.scryptSync(password,salt,64).toString('hex');const role=ownerEmail===key?'owner':'user';const r=await pool.query('insert into users(email,name,password_hash,password_salt,role,plan) values($1,$2,$3,$4,$5,$6) returning id,email,name,role,plan',[key,String(name||key.split('@')[0]).slice(0,120),hash,salt,role,'free']);res.status(201).json({user:r.rows[0],token:makeToken(r.rows[0])});}catch(e){console.error('register failed',e);res.status(500).json({error:'REGISTER_FAILED'});}});
app.post('/auth/login',requireDb,async(req,res)=>{try{const key=String(req.body?.email||'').trim().toLowerCase();let u=(await pool.query('select id,email,name,password_hash,password_salt,role,plan from users where email=$1',[key])).rows[0];if(!u)return res.status(401).json({error:'INVALID_CREDENTIALS'});const h=crypto.scryptSync(String(req.body?.password||''),u.password_salt,64).toString('hex');if(h.length!==u.password_hash.length||!crypto.timingSafeEqual(Buffer.from(h,'hex'),Buffer.from(u.password_hash,'hex')))return res.status(401).json({error:'INVALID_CREDENTIALS'});if(ownerEmail===key&&u.role!=='owner'){u=(await pool.query("update users set role='owner',updated_at=now() where id=$1 returning id,email,name,password_hash,password_salt,role,plan",[u.id])).rows[0];}const {password_hash,password_salt,...safe}=u;res.json({user:safe,token:makeToken(safe)});}catch(e){res.status(500).json({error:'LOGIN_FAILED'});}});
app.get('/auth/me',auth,requireDb,async(req,res)=>{const u=(await pool.query('select id,email,name,role,plan from users where id=$1',[req.user.sub])).rows[0];if(!u)return res.status(404).json({error:'USER_NOT_FOUND'});res.json(u);});

app.get('/projects',auth,requireDb,async(req,res)=>{const r=await pool.query('select id,name,type,data,version,created_at,updated_at from projects where owner_id=$1 order by updated_at desc',[req.user.sub]);res.json({projects:r.rows});});
app.post('/projects',auth,requireDb,async(req,res)=>{const {name='Untitled Project',type='video',data={}}=req.body||{};const r=await pool.query('insert into projects(owner_id,name,type,data) values($1,$2,$3,$4) returning *',[req.user.sub,String(name).slice(0,120),type,data]);res.status(201).json(r.rows[0]);});
app.get('/projects/:id',auth,requireDb,async(req,res)=>{const r=await pool.query('select * from projects where id=$1 and owner_id=$2',[req.params.id,req.user.sub]);if(!r.rowCount)return res.status(404).json({error:'PROJECT_NOT_FOUND'});res.json(r.rows[0]);});
app.put('/projects/:id',auth,requireDb,async(req,res)=>{const expected=Number(req.headers['if-match']||0);const current=(await pool.query('select * from projects where id=$1 and owner_id=$2',[req.params.id,req.user.sub])).rows[0];if(!current)return res.status(404).json({error:'PROJECT_NOT_FOUND'});if(expected&&expected!==current.version)return res.status(409).json({error:'PROJECT_CONFLICT',serverVersion:current.version,project:current});const name=req.body?.name??current.name,type=req.body?.type??current.type,data=req.body?.data??current.data;const r=await pool.query('update projects set name=$1,type=$2,data=$3,version=version+1,updated_at=now() where id=$4 and owner_id=$5 returning *',[String(name).slice(0,120),type,data,req.params.id,req.user.sub]);res.json(r.rows[0]);});
app.delete('/projects/:id',auth,requireDb,async(req,res)=>{const r=await pool.query('delete from projects where id=$1 and owner_id=$2',[req.params.id,req.user.sub]);if(!r.rowCount)return res.status(404).json({error:'PROJECT_NOT_FOUND'});res.sendStatus(204);});

app.post('/storage/presign',auth,requireDb,requireStorage,async(req,res)=>{try{const {name,mimeType='application/octet-stream',size=0}=req.body||{};const err=validateUpload({name,mimeType,size});if(err)return res.status(400).json({error:err});const id=crypto.randomUUID();const clean=safeName(name);const key=`users/${req.user.sub}/assets/${id}/${clean}`;await pool.query('insert into assets(id,owner_id,name,mime_type,size_bytes,storage_key,status) values($1,$2,$3,$4,$5,$6,$7)',[id,req.user.sub,name,mimeType,Number(size),key,'pending']);const url=await getSignedUrl(s3,new PutObjectCommand({Bucket:process.env.S3_BUCKET,Key:key,ContentType:mimeType,ContentLength:Number(size)}),{expiresIn:PRESIGN_TTL});res.json({assetId:id,key,uploadUrl:url,expiresIn:PRESIGN_TTL,headers:{'Content-Type':mimeType}});}catch(e){console.error(e);res.status(500).json({error:'PRESIGN_FAILED'});}});
app.post('/storage/assets/:id/complete',auth,requireDb,requireStorage,async(req,res)=>{try{const a=(await pool.query('select * from assets where id=$1 and owner_id=$2',[req.params.id,req.user.sub])).rows[0];if(!a)return res.status(404).json({error:'ASSET_NOT_FOUND'});const head=await s3.send(new HeadObjectCommand({Bucket:process.env.S3_BUCKET,Key:a.storage_key}));const actual=Number(head.ContentLength||0);if(actual!==Number(a.size_bytes))return res.status(400).json({error:'SIZE_MISMATCH',expected:Number(a.size_bytes),actual});const r=await pool.query("update assets set status='ready',etag=$1,uploaded_at=now(),updated_at=now() where id=$2 and owner_id=$3 returning id,name,mime_type,size_bytes,storage_key,status,etag,uploaded_at,created_at",[String(head.ETag||'').replaceAll('"',''),a.id,req.user.sub]);res.json(r.rows[0]);}catch(e){console.error(e);res.status(400).json({error:'UPLOAD_NOT_FOUND_OR_INVALID'});}});
app.get('/storage/assets/:id/download',auth,requireDb,requireStorage,async(req,res)=>{try{const a=(await pool.query('select * from assets where id=$1 and owner_id=$2 and status=$3',[req.params.id,req.user.sub,'ready'])).rows[0];if(!a)return res.status(404).json({error:'ASSET_NOT_READY'});const url=await getSignedUrl(s3,new GetObjectCommand({Bucket:process.env.S3_BUCKET,Key:a.storage_key}),{expiresIn:DOWNLOAD_TTL});res.json({assetId:a.id,downloadUrl:url,expiresIn:DOWNLOAD_TTL});}catch(e){res.status(500).json({error:'DOWNLOAD_URL_FAILED'});}});
app.get('/storage/assets',auth,requireDb,async(req,res)=>{const r=await pool.query('select id,name,mime_type,size_bytes,storage_key,status,etag,uploaded_at,created_at from assets where owner_id=$1 order by created_at desc',[req.user.sub]);res.json({assets:r.rows});});
app.delete('/storage/assets/:id',auth,requireDb,requireStorage,async(req,res)=>{try{const a=(await pool.query('select id,storage_key from assets where id=$1 and owner_id=$2',[req.params.id,req.user.sub])).rows[0];if(!a)return res.status(404).json({error:'ASSET_NOT_FOUND'});await s3.send(new DeleteObjectCommand({Bucket:process.env.S3_BUCKET,Key:a.storage_key}));await pool.query('delete from assets where id=$1 and owner_id=$2',[a.id,req.user.sub]);res.sendStatus(204);}catch(e){console.error('asset delete',e);res.status(500).json({error:'ASSET_DELETE_FAILED'});}});
app.post('/share-links',auth,requireDb,async(req,res)=>{try{const {assetId,expiresInHours=168}=req.body||{};if(!assetId)return res.status(400).json({error:'ASSET_REQUIRED'});const a=(await pool.query('select id from assets where id=$1 and owner_id=$2 and status=$3',[assetId,req.user.sub,'ready'])).rows[0];if(!a)return res.status(404).json({error:'ASSET_NOT_READY'});const token=crypto.randomBytes(24).toString('base64url');const hours=Math.max(1,Math.min(720,Number(expiresInHours)||168));const r=await pool.query('insert into share_links(token,owner_id,asset_id,expires_at) values($1,$2,$3,now()+($4 * interval \'1 hour\')) returning token,expires_at',[token,req.user.sub,assetId,hours]);const origin=process.env.PUBLIC_BASE_URL||`${req.protocol}://${req.get('host')}`;res.status(201).json({token:r.rows[0].token,expiresAt:r.rows[0].expires_at,shareUrl:`${origin}/s/${r.rows[0].token}`});}catch(e){console.error('share link',e);res.status(500).json({error:'SHARE_LINK_CREATE_FAILED'});}});
app.delete('/share-links/:token',auth,requireDb,async(req,res)=>{const r=await pool.query('delete from share_links where token=$1 and owner_id=$2',[req.params.token,req.user.sub]);if(!r.rowCount)return res.status(404).json({error:'SHARE_LINK_NOT_FOUND'});res.sendStatus(204);});
app.get('/s/:token',requireDb,requireStorage,async(req,res)=>{try{const l=(await pool.query('select * from share_links where token=$1 and revoked_at is null and expires_at>now()',[req.params.token])).rows[0];if(!l)return res.status(404).send('CreatorOS share link is invalid or expired.');if(!l.asset_id)return res.status(404).send('This project link is not downloadable yet.');const a=(await pool.query('select name,storage_key,mime_type from assets where id=$1 and status=\'ready\'',[l.asset_id])).rows[0];if(!a)return res.status(404).send('Shared asset is unavailable.');const url=await getSignedUrl(s3,new GetObjectCommand({Bucket:process.env.S3_BUCKET,Key:a.storage_key,ResponseContentDisposition:`inline; filename="${safeName(a.name)}"`,ResponseContentType:a.mime_type}),{expiresIn:DOWNLOAD_TTL});res.redirect(url);}catch(e){console.error('share resolve',e);res.status(500).send('CreatorOS share link failed.');}});


const activeJobs = new Map();

async function downloadAssetToTemp(asset) {
  const url = await getSignedUrl(s3, new GetObjectCommand({Bucket: process.env.S3_BUCKET, Key: asset.storage_key}), {expiresIn: 600});
  const dir = await fs.mkdtemp('/tmp/creatoros-');
  const input = dir + '/' + safeName(asset.name);
  const response = await fetch(url);
  if (!response.ok || !response.body) throw new Error('SOURCE_DOWNLOAD_FAILED');
  await pipeline(response.body, createWriteStream(input));
  return {dir, input};
}

function runFfmpeg(args, jobId, durationSeconds=0) {
  return new Promise((resolve, reject) => {
    const p = spawn('ffmpeg', ['-y','-progress','pipe:1','-nostats',...args], {stdio:['ignore','pipe','pipe']});
    let stderr='', lastProgress=0;
    p.stdout.on('data', d => {
      const lines=d.toString().split(/\r?\n/);
      for(const line of lines){
        if(!line.startsWith('out_time_ms=')) continue;
        const ms=Number(line.slice(12)); if(!Number.isFinite(ms)||!durationSeconds) continue;
        const ratio=Math.max(0,Math.min(1,ms/1000000/durationSeconds));
        const progress=Math.round(10+ratio*80);
        if(progress!==lastProgress){lastProgress=progress;pool.query('update processing_jobs set progress=$1,updated_at=now() where id=$2',[progress,jobId]).catch(()=>{});}
      }
    });
    p.stderr.on('data', d => { stderr += d.toString().slice(-8000); });
    p.on('error', reject);
    p.on('close', code => code === 0 ? resolve() : reject(new Error('FFMPEG_FAILED:'+stderr.slice(-1800))));
    activeJobs.set(jobId, {process:p});
  });
}

async function createJob(userId, kind, payload) {
  const r = await pool.query('insert into processing_jobs(owner_id,kind,status,progress,payload) values($1,$2,$3,$4,$5) returning *',
    [userId,kind,'queued',0,payload]);
  return r.rows[0];
}

async function finishJob(jobId, status, progress, output) {
  await pool.query('update processing_jobs set status=$1,progress=$2,output=$3,updated_at=now() where id=$4',
    [status,progress,output||null,jobId]);
  activeJobs.delete(jobId);
}



function projectUs(n){return Number(n||0)/1e6;}
function projectSec(c){return Math.max(0,projectUs(c?.startUs));}
function projectDur(c){return Math.max(.01,projectUs(c?.trimOutUs)-projectUs(c?.trimInUs));}
function projectEsc(s){return String(s??'').replaceAll('\\','\\\\').replaceAll(':','\\:').replaceAll("'","\\'").replaceAll('[','\\[').replaceAll(']','\\]');}
function projectAtempo(speed){let s=Number(speed||1),p=[];while(s>2){p.push('atempo=2');s/=2;}while(s<.5){p.push('atempo=0.5');s/=0.5;}if(Math.abs(s-1)>.001)p.push('atempo='+s.toFixed(6));return p;}
function projectFlat(p,kind){return (p.tracks||[]).filter(t=>t.kind===kind).flatMap(t=>(t.clips||[]).map(c=>({...c,trackKind:kind}))).filter(c=>c.sourcePath);}
function projectLength(p){let m=1;for(const t of p.tracks||[])for(const c of t.clips||[])m=Math.max(m,projectSec(c)+projectDur(c)/Math.max(.25,Number(c.speed||1)));return m+.25;}

function audioAutomationExpr(points, fallback, timeExpr='t', offset=0, timeScale=1, maxTime=Infinity) {
  if (!Array.isArray(points) || !points.length) return String(fallback);
  const pts=points.map(p=>({t:(Number(p?.time)-Number(offset))/Math.max(.000001,Number(timeScale)||1),v:Number(p?.value)}))
    .filter(p=>Number.isFinite(p.t)&&Number.isFinite(p.v)&&p.t>=0&&p.t<=maxTime)
    .sort((a,b)=>a.t-b.t);
  if(!pts.length)return String(fallback);
  const q=n=>Number(n).toFixed(6);
  if(pts.length===1)return q(pts[0].v);
  let expr=q(pts[pts.length-1].v);
  for(let i=pts.length-2;i>=0;i--){const a=pts[i],b=pts[i+1],s=(b.v-a.v)/Math.max(.000001,b.t-a.t);expr=`if(lt(${timeExpr},${q(b.t)}),${q(a.v)}+(${q(s)})*(${timeExpr}-${q(a.t)}),${expr})`;}
  return `if(lt(${timeExpr},${q(pts[0].t)}),${q(pts[0].v)},${expr})`;
}
function escapeFilterExpr(expr){return String(expr).replaceAll('\\','\\\\').replaceAll(',','\\,');}
function keyframeExpr(clip, property, fallback, startGlobal, localDuration, timeExpr='t'){
  const raw=clip?.keyframes?.[property];
  if(!raw || typeof raw!=='object') return String(fallback);
  const pts=Object.entries(raw).map(([time,value])=>({t:(Number(time)/1e6)-Number(startGlobal),v:Number(value)}))
    .filter(p=>Number.isFinite(p.t)&&Number.isFinite(p.v)&&p.t>=0&&p.t<=localDuration)
    .sort((a,b)=>a.t-b.t);
  if(!pts.length)return String(fallback);
  const q=n=>Number(n).toFixed(6);
  if(pts.length===1)return q(pts[0].v);
  let expr=q(pts[pts.length-1].v);
  for(let i=pts.length-2;i>=0;i--){const a=pts[i],b=pts[i+1],s=(b.v-a.v)/Math.max(.000001,b.t-a.t);expr=`if(lt(${timeExpr},${q(b.t)}),${q(a.v)}+(${q(s)})*(${timeExpr}-${q(a.t)}),${expr})`;}
  return `if(lt(${timeExpr},${q(pts[0].t)}),${q(pts[0].v)},${expr})`;
}
function productionBlendMode(mode){
  const m=String(mode||'normal').toLowerCase();
  return ['screen','multiply','overlay','lighten','darken'].includes(m)?m:'normal';
}
function productionNeutralColor(mode){
  switch(productionBlendMode(mode)){
    case 'multiply': return 'white';
    case 'overlay': return 'gray';
    case 'lighten': return 'black';
    case 'darken': return 'white';
    case 'screen': return 'black';
    default: return 'black';
  }
}
function buildProductionProjectArgs(job, output){
  const p=job.project||{}, videos=projectFlat(p,'video'), audios=projectFlat(p,'audio'), overlays=projectFlat(p,'overlay');
  const texts=(p.tracks||[]).filter(t=>t.kind==='text').flatMap(t=>t.clips||[]);
  if(!videos.length) throw new Error('No uploaded video clips. Import a video first.');
  const ex=p.export||{}, res=String(ex.resolution||'1080p');
  const [W,H]=res==='4K'?[3840,2160]:res==='720p'?[1280,720]:[1920,1080];
  const FPS=Math.max(1,Math.min(120,Number(ex.fps||30))), quality=String(ex.quality||'High');
  const CRF=quality==='Ultra'?16:quality==='Standard'?24:20, D=projectLength(p);
  const inputs=[],vf=[],af=[];let ii=0;
  vf.push(`color=c=black:s=${W}x${H}:d=${D}:r=${FPS}[base0]`);
  let current='base0',vi=0;

  const addVideoLayer=(c,idx,label)=>{
    const st=projectUs(c.trimInUs),du=projectDur(c),start=projectSec(c),speed=Number(c.speed||1),clipDur=du/Math.max(.25,speed);
    let f=`[${idx}:v]trim=start=${st}:duration=${du},setpts=PTS-STARTPTS`;
    if(speed!==1)f+=`,setpts=${(1/speed).toFixed(6)}*PTS`;
    const ks=keyframeExpr(c,'scale',Number(c.width||1),start,clipDur);f+=`,scale=iw*(${ks}):ih*(${ks}):force_original_aspect_ratio=decrease,pad=iw:ih:(ow-iw)/2:(oh-ih)/2,format=rgba`;
    if(Number(c.brightness||0)!==0||Number(c.contrast||1)!==1||Number(c.saturation||1)!==1)f+=`,eq=brightness=${Number(c.brightness||0).toFixed(4)}:contrast=${Number(c.contrast||1).toFixed(4)}:saturation=${Number(c.saturation||1).toFixed(4)}`;
    if(Number(c.rotation||0)!==0||c.keyframes?.rotation){const kr=keyframeExpr(c,'rotation',Number(c.rotation||0),start,clipDur,`if(lt(t,${start.toFixed(6)}),0,t-${start.toFixed(6)})`);f+=`,rotate=(${kr}*PI/180):fillcolor=black`;}

    const localT=`if(lt(t,${start.toFixed(6)}),0,t-${start.toFixed(6)})`;
    const ko=keyframeExpr(c,'opacity',Number(c.opacity??1),start,clipDur,localT);
    const opacityExpr=Number(c.opacity??1).toFixed(4);
    if(c.transitionIn==='fade')f+=`,fade=t=in:st=0:d=${Math.min(2,Math.max(.05,Number(c.transitionInDuration??.35))).toFixed(3)}:alpha=1`;
    if(c.transitionOut==='fade')f+=`,fade=t=out:st=${Math.max(0,clipDur-Math.min(2,Math.max(.05,Number(c.transitionOutDuration??.35)))).toFixed(3)}:d=${Math.min(2,Math.max(.05,Number(c.transitionOutDuration??.35))).toFixed(3)}:alpha=1`;
    if(c.transitionIn==='dip_to_black')f+=`,fade=t=in:st=0:d=${Math.min(.35,Math.max(.05,clipDur/2)).toFixed(3)}`;
    if(c.transitionOut==='dip_to_black')f+=`,fade=t=out:st=${Math.max(0,clipDur-Math.min(.35,Math.max(.05,clipDur/2))).toFixed(3)}:d=${Math.min(.35,Math.max(.05,clipDur/2)).toFixed(3)}`;
    if(c.keyframes?.opacity||Math.abs(Number(c.opacity??1)-1)>.001)f+=`,geq=a='alpha(X,Y)*(${ko})'`;
    if(Number(c.opacity??1)<.999 && !c.keyframes?.opacity)f+=`,colorchannelmixer=aa=${opacityExpr}`;

    f+=`[${label}]`;vf.push(f);
    return {start,clipDur,localT,kx:keyframeExpr(c,'x',Number(c.x||0),start,clipDur,localT),ky:keyframeExpr(c,'y',Number(c.y||0),start,clipDur,localT),mode:productionBlendMode(c.blendMode?.name||c.blendMode)};
  };

  for(const c of videos){
    const idx=ii++;inputs.push('-i',c.sourcePath);const label=`v${vi++}`;const layer=addVideoLayer(c,idx,label);
    const out=`comp${vi}`;
    if(layer.mode==='normal'){
      vf.push(`[${current}][${label}]overlay=x=(W-w)*(${layer.kx}):y=(H-h)*(${layer.ky}):enable='between(t,${layer.start},${layer.start+layer.clipDur})':eof_action=pass[${out}]`);
    }else{
      const neutral=productionNeutralColor(layer.mode), n=`bm${vi}`;
      vf.push(`color=c=${neutral}:s=${W}x${H}:d=${D}:r=${FPS}[${n}]`);
      const placed=`bml${vi}`;
      vf.push(`[${n}][${label}]overlay=x=(W-w)*(${layer.kx}):y=(H-h)*(${layer.ky}):enable='between(t,${layer.start},${layer.start+layer.clipDur})':eof_action=pass[${placed}]`);
      const opacity=Number(c.opacity??1).toFixed(4);
      vf.push(`[${current}][${placed}]blend=all_mode=${layer.mode}:all_opacity=${opacity}:shortest=0[${out}]`);
    }
    current=out;
  }

  for(const c of overlays){
    const idx=ii++;inputs.push('-i',c.sourcePath);const st=projectUs(c.trimInUs),du=projectDur(c),start=projectSec(c),speed=Number(c.speed||1),clipDur=du/Math.max(.25,speed),label=`ov${idx}`;
    let f=`[${idx}:v]trim=start=${st}:duration=${du},setpts=PTS-STARTPTS`;if(speed!==1)f+=`,setpts=${(1/speed).toFixed(6)}*PTS`;
    f+=`,scale=iw*${Number(c.width||.35).toFixed(5)}:ih*${Number(c.height||.35).toFixed(5)}:force_original_aspect_ratio=decrease,format=rgba`;
    const localT=`if(lt(t,${start.toFixed(6)}),0,t-${start.toFixed(6)})`,kx=keyframeExpr(c,'x',Number(c.x||.5),start,clipDur,localT),ky=keyframeExpr(c,'y',Number(c.y||.5),start,clipDur,localT),ko=keyframeExpr(c,'opacity',Number(c.opacity??1),start,clipDur,localT);
    if(c.keyframes?.opacity||Math.abs(Number(c.opacity??1)-1)>.001)f+=`,geq=a='alpha(X,Y)*(${ko})'`;
    if(c.transitionIn==='fade')f+=`,fade=t=in:st=0:d=${Math.min(.35,Math.max(.05,clipDur/2)).toFixed(3)}:alpha=1`;
    if(c.transitionOut==='fade')f+=`,fade=t=out:st=${Math.max(0,clipDur-Math.min(.35,Math.max(.05,clipDur/2))).toFixed(3)}:d=${Math.min(.35,Math.max(.05,clipDur/2)).toFixed(3)}:alpha=1`;
    f+=`[${label}]`;vf.push(f);
    const out=`compov${idx}`,mode=productionBlendMode(c.blendMode?.name||c.blendMode);
    if(mode==='normal')vf.push(`[${current}][${label}]overlay=x=(W-w)*(${kx}):y=(H-h)*(${ky}):enable='between(t,${start},${start+clipDur})':eof_action=pass[${out}]`);
    else{
      const neutral=productionNeutralColor(mode),n=`ovbm${idx}`,placed=`ovbml${idx}`;
      vf.push(`color=c=${neutral}:s=${W}x${H}:d=${D}:r=${FPS}[${n}]`);
      vf.push(`[${n}][${label}]overlay=x=(W-w)*(${kx}):y=(H-h)*(${ky}):enable='between(t,${start},${start+clipDur})':eof_action=pass[${placed}]`);
      vf.push(`[${current}][${placed}]blend=all_mode=${mode}:all_opacity=${Number(c.opacity??1).toFixed(4)}:shortest=0[${out}]`);
    }
    current=out;
  }

  let ti=0;for(const c of texts){const start=projectSec(c),end=start+projectDur(c)/Math.max(.25,Number(c.speed||1)),txt=projectEsc(c.text||c.name||'Text'),out=`text${ti++}`;vf.push(`[${current}]drawtext=text='${txt}':x=(w-text_w)/2:y=h-text_h-60:fontsize=${Number(c.fontSize||48)}:fontcolor=white:borderw=2:bordercolor=black:enable='between(t,${start},${end})'[${out}]`);current=out;}
  const audioLabels=[];
  for(const c of audios){
    const idx=ii++;inputs.push('-i',c.sourcePath);const st=projectUs(c.trimInUs),du=projectDur(c),delay=Math.round(projectSec(c)*1000),label=`aud${idx}`;
    let f=`[${idx}:a]atrim=start=${st}:duration=${du},asetpts=PTS-STARTPTS`;f+=','+projectAtempo(Number(c.speed||1)).join(',');
    if(delay)f+=`,adelay=${delay}|${delay}`;if(c.muted)f+=',volume=0';else if(Number(c.volume||1)!==1)f+=`,volume=${Math.max(0,Math.min(2,Number(c.volume||1))).toFixed(4)}`;f+=`[${label}]`;af.push(f);audioLabels.push(label);
  }
  for(const c of videos){
    const idx=ii++;inputs.push('-i',c.sourcePath);const st=projectUs(c.trimInUs),du=projectDur(c),delay=Math.round(projectSec(c)*1000),label=`va${idx}`;
    let f=`[${idx}:a]atrim=start=${st}:duration=${du},asetpts=PTS-STARTPTS`;f+=','+projectAtempo(Number(c.speed||1)).join(',');
    if(delay)f+=`,adelay=${delay}|${delay}`;if(c.muted)f+=',volume=0';else if(Number(c.volume||1)!==1)f+=`,volume=${Math.max(0,Math.min(2,Number(c.volume||1))).toFixed(4)}`;f+=`[${label}]`;af.push(f);audioLabels.push(label);
  }
  let aout=null;if(audioLabels.length){af.push(audioLabels.map(x=>`[${x}]`).join('')+`amix=inputs=${audioLabels.length}:duration=longest:dropout_transition=0,aresample=async=1:first_pts=0[aout]`);aout='aout';}
  const filter=[...vf,...af].join(';'),args=[...inputs,'-filter_complex',filter,'-map',`[${current}]`];
  if(aout)args.push('-map',`[${aout}]`);else args.push('-an');
  args.push('-t',D.toFixed(3),'-r',String(FPS),'-c:v','libx264','-preset',quality==='Ultra'?'medium':'veryfast','-crf',String(CRF),'-pix_fmt','yuv420p');
  if(aout)args.push('-c:a','aac','-b:a','192k');args.push('-movflags','+faststart','-map_metadata','-1','-threads','0',output);
  job.duration=D;return args;
}

function validateProductionProject(p){
  const errors=[],ids=new Set(),ex=p?.export||{},tracks=p?.tracks||[];
  if(!['720p','1080p','4K'].includes(String(ex.resolution||'1080p')))errors.push('Unsupported resolution');
  if(![24,30,60].includes(Number(ex.fps||30)))errors.push('FPS must be 24, 30 or 60');
  if(!['Standard','High','Ultra'].includes(String(ex.quality||'High')))errors.push('Unsupported quality');
  let videos=0,clips=0;
  for(const t of tracks)for(const c of (t.clips||[])){clips++;if(ids.has(c.id))errors.push(\`Duplicate clip id: \${c.id}\`);ids.add(c.id);const src=Number(c.sourceDurationUs||0),tin=Number(c.trimInUs||0),tout=Number(c.trimOutUs||0),speed=Number(c.speed||1);if(src<=0||tin<0||tout<=tin||tout>src)errors.push(\`\${c.name||c.id}: invalid trim range\`);if(speed<.25||speed>4)errors.push(\`\${c.name||c.id}: invalid speed\`);if(c.kind==='video')videos++;}
  if(videos===0)errors.push('No video clips');if(clips>300)errors.push('Project has too many clips');return {ok:errors.length===0,errors};
}


app.post('/jobs/video/render-project',auth,requireDb,requireStorage,async(req,res)=>{
  try{
    const project=req.body?.project||{}, mappings=Array.isArray(req.body?.assets)?req.body.assets:[];
    const check=validateProductionProject(project);if(!check.ok)return res.status(422).json(check);
    const map=new Map(mappings.map(x=>[String(x.clipId),String(x.assetId)]));
    const media=(project.tracks||[]).flatMap(t=>(t.clips||[]).filter(c=>['video','audio','overlay'].includes(c.kind)));
    if(media.some(c=>!map.has(String(c.id))))return res.status(400).json({error:'PROJECT_ASSET_MAPPING_REQUIRED',missing:media.filter(c=>!map.has(String(c.id))).map(c=>c.id)});
    const ids=[...new Set(media.map(c=>map.get(String(c.id))))];
    const rows=(await pool.query('select * from assets where owner_id=$1 and status=$2 and id=any($3::uuid[])',[req.user.sub,'ready',ids])).rows;
    if(rows.length!==ids.length)return res.status(404).json({error:'PROJECT_ASSET_NOT_READY'});
    const job=await createJob(req.user.sub,'video_render_project',{project,assets:mappings});
    res.status(202).json({id:job.id,status:job.status,progress:0});
    (async()=>{
      let dir;
      try{
        await pool.query('update processing_jobs set status=$1,progress=$2,updated_at=now() where id=$3',['running',2,job.id]);
        dir=await fs.mkdtemp('/tmp/creatoros-project-');
        const byId=new Map(rows.map(a=>[String(a.id),a]));
        const sourceByClip=new Map();
        const downloadedDirs=[];
        for(const m of mappings){
          const asset=byId.get(String(m.assetId));if(!asset)throw new Error('PROJECT_ASSET_NOT_READY');
          const downloaded=await downloadAssetToTemp(asset);
          downloadedDirs.push(downloaded.dir);
          sourceByClip.set(String(m.clipId),downloaded.input);
        }
        const normalized=JSON.parse(JSON.stringify(project));
        for(const t of normalized.tracks||[])for(const c of t.clips||[])if(sourceByClip.has(String(c.id)))c.sourcePath=sourceByClip.get(String(c.id));
        const output=dir+'/render.mp4';const args=buildProductionProjectArgs({project:normalized},output);
        await pool.query('update processing_jobs set progress=$1,updated_at=now() where id=$2',[10,job.id]);
        await runFfmpeg(args,job.id,projectLength(normalized));
        await pool.query('update processing_jobs set progress=$1,updated_at=now() where id=$2',[92,job.id]);
        const key='users/'+req.user.sub+'/outputs/'+job.id+'/project.mp4';
        await s3.send(new PutObjectCommand({Bucket:process.env.S3_BUCKET,Key:key,Body:await fs.readFile(output),ContentType:'video/mp4'}));
        await finishJob(job.id,'completed',100,{key,mimeType:'video/mp4',name:'CreatorOS-Project-'+job.id+'.mp4'});
      }catch(e){console.error('project render job',job.id,e);await finishJob(job.id,'failed',0,{error:e.message});}
      finally{if(dir)await fs.rm(dir,{recursive:true,force:true}).catch(()=>{});for(const d of (downloadedDirs||[]))await fs.rm(d,{recursive:true,force:true}).catch(()=>{});}
    })();
  }catch(e){console.error('project render submit',e);res.status(500).json({error:'PROJECT_RENDER_JOB_FAILED'});}
});

app.post('/jobs/video/render',auth,requireDb,requireStorage,async(req,res)=>{
  try {
    const {assetId, enhancement={}}=req.body||{};
    const asset=(await pool.query('select * from assets where id=$1 and owner_id=$2 and status=$3',[assetId,req.user.sub,'ready'])).rows[0];
    if(!asset)return res.status(404).json({error:'ASSET_NOT_READY'});
    const job=await createJob(req.user.sub,'video_render',{assetId,enhancement});
    res.status(202).json({id:job.id,status:job.status,progress:0});
    (async()=>{
      let tmp;
      try {
        await pool.query('update processing_jobs set status=$1,progress=$2,updated_at=now() where id=$3',['running',5,job.id]);
        tmp=await downloadAssetToTemp(asset);
        const output=tmp.dir+'/output.mp4';
        const e=enhancement||{};
        const filters=[];
        if(Number(e.brightness)) filters.push('eq=brightness='+Math.max(-1,Math.min(1,Number(e.brightness))));
        if(Number(e.contrast) && Number(e.contrast)!==1) filters.push('eq=contrast='+Math.max(0,Math.min(4,Number(e.contrast))));
        if(e.denoise) filters.push('hqdn3d=1.5:1.5:6:6');
        if(e.sharpen) filters.push('unsharp=5:5:0.7:5:5:0');
        const args=['-i',tmp.input];
        if(filters.length) args.push('-vf',filters.join(','));
        args.push('-c:v','libx264','-preset','veryfast','-crf','20','-c:a','aac','-b:a','192k',output);
        await pool.query('update processing_jobs set progress=$1,updated_at=now() where id=$2',[20,job.id]);
        await runFfmpeg(args,job.id);
        const key='users/'+req.user.sub+'/outputs/'+job.id+'/output.mp4';
        const body=await fs.readFile(output);
        await s3.send(new PutObjectCommand({Bucket:process.env.S3_BUCKET,Key:key,Body:body,ContentType:'video/mp4'}));
        const result={key,mimeType:'video/mp4',name:'CreatorOS-'+job.id+'.mp4'};
        await finishJob(job.id,'completed',100,result);
      } catch(e) { console.error('video job',job.id,e); await finishJob(job.id,'failed',0,{error:e.message}); }
      finally { if(tmp) await fs.rm(tmp.dir,{recursive:true,force:true}).catch(()=>{}); }
    })();
  } catch(e){ console.error(e); res.status(500).json({error:'VIDEO_JOB_FAILED'}); }
});

app.post('/jobs/audio/clean',auth,requireDb,requireStorage,async(req,res)=>{
  try {
    const {assetId}=req.body||{};
    const asset=(await pool.query('select * from assets where id=$1 and owner_id=$2 and status=$3',[assetId,req.user.sub,'ready'])).rows[0];
    if(!asset)return res.status(404).json({error:'ASSET_NOT_READY'});
    if(!String(asset.mime_type||'').startsWith('audio/')) return res.status(400).json({error:'AUDIO_ASSET_REQUIRED'});
    const job=await createJob(req.user.sub,'audio_clean',{assetId});
    res.status(202).json({id:job.id,status:job.status,progress:0});
    (async()=>{
      let tmp;
      try {
        await pool.query('update processing_jobs set status=$1,progress=$2,updated_at=now() where id=$3',['running',5,job.id]);
        tmp=await downloadAssetToTemp(asset);
        const output=tmp.dir+'/cleaned.wav';
        await pool.query('update processing_jobs set progress=$1,updated_at=now() where id=$2',[20,job.id]);
        await runFfmpeg(['-i',tmp.input,'-af','highpass=f=70,lowpass=f=16000,afftdn=nr=12:nf=-35,loudnorm=I=-14:TP=-1.0:LRA=11','-c:a','pcm_s16le',output],job.id);
        const key='users/'+req.user.sub+'/outputs/'+job.id+'/cleaned.wav';
        await s3.send(new PutObjectCommand({Bucket:process.env.S3_BUCKET,Key:key,Body:await fs.readFile(output),ContentType:'audio/wav'}));
        await finishJob(job.id,'completed',100,{key,mimeType:'audio/wav',name:'CreatorOS-Cleaned-'+job.id+'.wav'});
      } catch(e) { console.error('audio clean job',job.id,e); await finishJob(job.id,'failed',0,{error:e.message}); }
      finally { if(tmp) await fs.rm(tmp.dir,{recursive:true,force:true}).catch(()=>{}); }
    })();
  } catch(e){ console.error(e); res.status(500).json({error:'AUDIO_JOB_FAILED'}); }
});

app.post('/jobs/audio/extract',auth,requireDb,requireStorage,async(req,res)=>{
  try {
    const {assetId}=req.body||{};
    const asset=(await pool.query('select * from assets where id=$1 and owner_id=$2 and status=$3',[assetId,req.user.sub,'ready'])).rows[0];
    if(!asset)return res.status(404).json({error:'ASSET_NOT_READY'});
    if(!String(asset.mime_type||'').startsWith('video/'))return res.status(400).json({error:'VIDEO_ASSET_REQUIRED'});
    const job=await createJob(req.user.sub,'audio_extract',{assetId});
    res.status(202).json({id:job.id,status:job.status,progress:0});
    (async()=>{
      let tmp;
      try{
        await pool.query('update processing_jobs set status=$1,progress=$2,updated_at=now() where id=$3',['running',5,job.id]);
        tmp=await downloadAssetToTemp(asset);
        const output=tmp.dir+'/extracted.wav';
        await pool.query('update processing_jobs set progress=$1,updated_at=now() where id=$2',[20,job.id]);
        await runFfmpeg(['-i',tmp.input,'-map','0:a:0','-vn','-c:a','pcm_s16le','-ar','48000','-ac','2',output],job.id);
        const key='users/'+req.user.sub+'/outputs/'+job.id+'/extracted.wav';
        await s3.send(new PutObjectCommand({Bucket:process.env.S3_BUCKET,Key:key,Body:await fs.readFile(output),ContentType:'audio/wav'}));
        await finishJob(job.id,'completed',100,{key,mimeType:'audio/wav',name:'CreatorOS-Extracted-'+job.id+'.wav'});
      }catch(e){console.error('audio extract job',job.id,e);await finishJob(job.id,'failed',0,{error:e.message});}
      finally{if(tmp)await fs.rm(tmp.dir,{recursive:true,force:true}).catch(()=>{});}
    })();
  } catch(e){console.error(e);res.status(500).json({error:'AUDIO_EXTRACT_JOB_FAILED'});}
});


app.post('/jobs/audio/mixdown',auth,requireDb,requireStorage,async(req,res)=>{
  try {
    const body=req.body||{}, tracks=Array.isArray(body.tracks)?body.tracks:[];
    const assetIds=[...new Set(tracks.flatMap(t=>(Array.isArray(t.clips)?t.clips:[]).map(c=>c.assetId).filter(Boolean)))];
    if(!assetIds.length)return res.status(400).json({error:'AUDIO_ASSETS_REQUIRED'});
    const rows=(await pool.query('select * from assets where owner_id=$1 and status=$2 and id=any($3::uuid[])',[req.user.sub,'ready',assetIds])).rows;
    const assets=new Map(rows.map(a=>[a.id,a]));
    if(rows.length!==assetIds.length)return res.status(400).json({error:'AUDIO_ASSET_MAPPING_INVALID'});
    for(const a of rows)if(!String(a.mime_type||'').startsWith('audio/'))return res.status(400).json({error:'AUDIO_ASSET_REQUIRED'});
    const format=String(body.format||'WAV').toUpperCase();
    if(!['WAV','MP3','M4A'].includes(format))return res.status(400).json({error:'UNSUPPORTED_AUDIO_FORMAT'});
    const job=await createJob(req.user.sub,'audio_mixdown',{tracks,format,masterGain:Number(body.masterGain??1),masterLimiter:Number(body.masterLimiter??.15),targetLufs:Number(body.targetLufs??-14),targetTruePeak:Number(body.targetTruePeak??-1),masteringEnabled:body.masteringEnabled!==false,busGain:body.busGain||{},busPan:body.busPan||{},busMute:body.busMute||{}});
    res.status(202).json({id:job.id,status:job.status,progress:0});
    (async()=>{
      const temps=[];
      try{
        await pool.query('update processing_jobs set status=$1,progress=$2,updated_at=now() where id=$3',['running',5,job.id]);
        const local=new Map();
        for(const [id,a] of assets){const tmp=await downloadAssetToTemp(a);temps.push(tmp);local.set(id,tmp.input);}
        const audibleTracks=tracks.filter(t=>!t.muted),hasSolo=audibleTracks.some(t=>t.solo),activeTracks=hasSolo?audibleTracks.filter(t=>t.solo):audibleTracks;
        const filters=[],labels=[],duckTargets=[],voiceLabels=[];let clipIndex=0;
        const assetList=[...assets.keys()];
        for(const t of activeTracks){
          const trackGain=Math.max(0,Math.min(2,Number(t.volume??1))),bus=String(t.bus||'Master');
          const busGain=Math.max(0,Math.min(2,Number((body.busGain||{})[bus]??1)));
          if(Boolean((body.busMute||{})[bus]))continue;
          const busPan=Math.max(-1,Math.min(1,Number((body.busPan||{})[bus]??0))),trackPan=Math.max(-1,Math.min(1,Number(t.pan??0)));
          for(const c of (Array.isArray(t.clips)?t.clips:[])){
            const input=local.get(c.assetId);if(!input)continue;
            const sourceIndex=assetList.indexOf(c.assetId);if(sourceIndex<0)continue;
            const label='ac'+clipIndex++,speed=Math.max(.25,Math.min(4,Number(c.speed??1))),start=Math.max(0,Number(c.start??0)),tin=Math.max(0,Number(c.trimIn??0)),tout=Math.max(tin+.01,Number(c.trimOut??60));
            const clipDuration=Math.max(.01,(tout-tin)/speed);
            let f='['+sourceIndex+':a]atrim=start='+tin.toFixed(4)+':end='+tout.toFixed(4)+',asetpts=PTS-STARTPTS';
            if(Math.abs(speed-1)>.001)f+=','+projectAtempo(speed).join(',');
            const gain=Math.max(0,Math.min(4,Number(c.volume??1)*trackGain*busGain));
            if(c.muted)f+=',volume=0';
            else {
              const clipAuto=Array.isArray(c.volumeKeyframes)&&c.volumeKeyframes.length
                ? audioAutomationExpr(c.volumeKeyframes,Number(c.volume??1),'t',0,1,Math.max(.01,(tout-tin)/speed))
                : String(Number(c.volume??1));
              const trackAuto=Array.isArray(t.volumeKeyframes)&&t.volumeKeyframes.length
                ? audioAutomationExpr(t.volumeKeyframes,trackGain,'t',start,1,Math.max(.01,(tout-tin)/speed))
                : String(trackGain);
              const volumeExpr='('+clipAuto+')*('+trackAuto+')*('+busGain+')';
              if(Math.abs(gain-1)>.001||c.volumeKeyframes?.length||t.volumeKeyframes?.length)f+=`,volume='${escapeFilterExpr(volumeExpr)}':eval=frame`;
            }
            const pan=Math.max(-1,Math.min(1,trackPan+busPan));
            const trackPanAuto=Array.isArray(t.panKeyframes)&&t.panKeyframes.length
              ? audioAutomationExpr(t.panKeyframes,trackPan,'t',start,1,Math.max(.01,(tout-tin)/speed))
              : String(trackPan);
            const panExpr='clip(-1,1,('+trackPanAuto+')+('+busPan+'))';
            if(Math.abs(pan)>.001||t.panKeyframes?.length)f+=`,stereotools=balance_in='${escapeFilterExpr(panExpr)}'`;
            if(!c.effectsBypass){
              const eqLow=Number(c.eqLow??c.eqGain??0),eqMid=Number(c.eqMid??c.eqGain??0),eqHigh=Number(c.eqHigh??c.eqGain??0);if(Math.abs(eqLow)>.01)f+=',equalizer=f=120:t=q:w=1:g='+Math.max(-12,Math.min(12,eqLow)).toFixed(3);if(Math.abs(eqMid)>.01)f+=',equalizer=f=1000:t=q:w=1:g='+Math.max(-12,Math.min(12,eqMid)).toFixed(3);if(Math.abs(eqHigh)>.01)f+=',equalizer=f=8000:t=q:w=1:g='+Math.max(-12,Math.min(12,eqHigh)).toFixed(3);
              const comp=Number(c.compressor??0);
              if(comp>.01){
                const threshold=c.compressorThreshold!=null?Number(c.compressorThreshold):(-18-comp*18);
                const ratio=c.compressorRatio!=null?Number(c.compressorRatio):(1+comp*7);
                const attack=c.compressorAttack!=null?Number(c.compressorAttack):20;
                const release=c.compressorRelease!=null?Number(c.compressorRelease):120;
                const makeup=c.compressorMakeup!=null?Number(c.compressorMakeup):(1+comp*1.5);
                f+=',acompressor=threshold='+Math.max(-80,Math.min(0,threshold)).toFixed(2)+'dB:ratio='+Math.max(1,Math.min(20,ratio)).toFixed(2)+':attack='+Math.max(.01,Math.min(2000,attack)).toFixed(2)+':release='+Math.max(.01,Math.min(9000,release)).toFixed(2)+':makeup='+Math.max(1,Math.min(64,makeup)).toFixed(3)+':detection=rms:link=average';
              }
              const gate=Number(c.gate??0);
              if(gate>.01){
                const threshold=c.gateThreshold!=null?Number(c.gateThreshold):(-60+gate*35);
                const range=c.gateRange!=null?Number(c.gateRange):(.06125+gate*.35);
                const ratio=c.gateRatio!=null?Number(c.gateRatio):(2+gate*6);
                const attack=c.gateAttack!=null?Number(c.gateAttack):10;
                const release=c.gateRelease!=null?Number(c.gateRelease):100;
                f+=',agate=threshold='+Math.max(-80,Math.min(0,threshold)).toFixed(2)+'dB:range='+Math.max(0,Math.min(1,range)).toFixed(4)+':ratio='+Math.max(1,Math.min(9000,ratio)).toFixed(2)+':attack='+Math.max(.01,Math.min(9000,attack)).toFixed(2)+':release='+Math.max(.01,Math.min(9000,release)).toFixed(2)+':detection=rms:link=average';
              }
              const lim=Number(c.limiter??0);if(lim>.01)f+=',alimiter=limit='+Math.max(.1,1-lim*.5).toFixed(3)+':level_in=1';
              const rev=Number(c.reverb??0);
              if(rev>.01){
                const preDelay=c.reverbPreDelay!=null?Number(c.reverbPreDelay):(40+rev*180);
                const decay=c.reverbDecay!=null?Number(c.reverbDecay):(.15+rev*.55);
                const mix=c.reverbMix!=null?Number(c.reverbMix):(.15+rev*.45);
                const d1=Math.max(5,Math.min(90000,preDelay));
                const d2=Math.max(10,Math.min(90000,d1*2));
                const dec1=Math.max(.01,Math.min(1,decay));
                const dec2=Math.max(.01,Math.min(1,decay*.5));
                f+=',aecho=1:'+Math.max(.05,Math.min(1,mix)).toFixed(3)+':'+d1.toFixed(1)+'|'+d2.toFixed(1)+':'+dec1.toFixed(3)+'|'+dec2.toFixed(3);
              }
            }
            if(Number(c.fadeIn??0)>.01)f+=',afade=t=in:st=0:d='+Math.min(10,clipDuration,Number(c.fadeIn)).toFixed(3);
            if(Number(c.fadeOut??0)>.01){const fadeOut=Math.min(10,clipDuration,Number(c.fadeOut));f+=',afade=t=out:st='+Math.max(0,clipDuration-fadeOut).toFixed(3)+':d='+fadeOut.toFixed(3);}
            if(start>0){const d=Math.round(start*1000);f+=',adelay='+d+'|'+d;}
            f+='['+label+']';filters.push(f);labels.push(label);if(bus==='Voice')voiceLabels.push(label);else if(Number(t.ducking??0)>.001)duckTargets.push({label,amount:Math.max(0,Math.min(1,Number(t.ducking??0)))});
          }
        }
        if(!labels.length)throw new Error('NO_AUDIBLE_CLIPS');
        const mixLabels=labels.slice();
        if(voiceLabels.length&&duckTargets.length){
          filters.push(voiceLabels.map(x=>'['+x+']').join('')+',amix=inputs='+voiceLabels.length+':duration=longest:dropout_transition=0,aresample=async=1:first_pts=0[ducksc]');
          let duckIndex=0;
          for(const target of duckTargets){
            const ratio=(1+target.amount*19).toFixed(3),out='ducked'+duckIndex++;
            filters.push('['+target.label+'][ducksc]sidechaincompress=threshold=0.1:ratio='+ratio+':attack=15:release=250:makeup=1:detection=rms:link=average['+out+']');
            const at=mixLabels.indexOf(target.label);if(at>=0)mixLabels[at]=out;
          }
        }
        const D=Math.max(.25,...activeTracks.flatMap(t=>(Array.isArray(t.clips)?t.clips:[])).map(c=>Number(c.start||0)+Math.max(.01,(Number(c.trimOut??60)-Number(c.trimIn??0))/Math.max(.25,Number(c.speed??1)))));
        filters.push(mixLabels.map(x=>'['+x+']').join('')+',amix=inputs='+mixLabels.length+':duration=longest:dropout_transition=0,aresample=async=1:first_pts=0[aout]');
        const masterGain=Math.max(0,Math.min(2,Number(body.masterGain??1)));
        if(Math.abs(masterGain-1)>.001)filters.push('[aout]volume='+masterGain.toFixed(5)+'[mastergain]');else filters.push('[aout]anull[mastergain]');
        if(body.masteringEnabled!==false){
          // Intentional order: gain -> loudness target -> final true-peak safety limiter -> fixed stereo 48 kHz.
          // loudnorm targets integrated LUFS and maximum true peak; alimiter is the deterministic final safety stage.
          const targetLufs=Math.max(-24,Math.min(-8,Number(body.targetLufs??-14)));
          const targetTruePeak=Math.max(-3,Math.min(0,Number(body.targetTruePeak??-1)));
          const limiterResponse=Math.max(0,Math.min(1,Number(body.masterLimiter??.15)));
          const attack=(10-(limiterResponse*5)).toFixed(2);
          const release=(80-(limiterResponse*30)).toFixed(2);
          const peakLimit=Math.pow(10,targetTruePeak/20);
          filters.push('[mastergain]loudnorm=I='+targetLufs.toFixed(2)+':TP='+targetTruePeak.toFixed(2)+':LRA=11[aoutnorm]');
          filters.push('[aoutnorm]alimiter=limit='+peakLimit.toFixed(6)+':level_in=1:level_out=1:attack='+attack+':release='+release+':level=disabled:latency=1[aoutlimited]');
          filters.push('[aoutlimited]anull[aoutfinal]');
        }else filters.push('[mastergain]anull[aoutfinal]');
        filters.push('[aoutfinal]aformat=sample_rates=48000:channel_layouts=stereo[aoutready]');
        const output=temps[0].dir+'/mixdown.'+format.toLowerCase(),args=['-y'];
        for(const [,tmp] of local)args.push('-i',tmp);
        args.push('-filter_complex',filters.join(';'),'-map','[aoutready]');
        if(format==='WAV')args.push('-c:a','pcm_s16le','-ar','48000',output);
        else if(format==='MP3')args.push('-c:a','libmp3lame','-b:a','320k',output);
        else args.push('-f','mp4','-c:a','aac','-b:a','256k','-movflags','+faststart',output);
        await pool.query('update processing_jobs set progress=$1,updated_at=now() where id=$2',[20,job.id]);
        await runFfmpeg(args,job.id,D);
        const mime=format==='WAV'?'audio/wav':format==='MP3'?'audio/mpeg':'audio/mp4',ext=format.toLowerCase(),key='users/'+req.user.sub+'/outputs/'+job.id+'/mixdown.'+ext;
        await s3.send(new PutObjectCommand({Bucket:process.env.S3_BUCKET,Key:key,Body:await fs.readFile(output),ContentType:mime}));
        await finishJob(job.id,'completed',100,{key,mimeType:mime,name:'CreatorOS-Mixdown-'+job.id+'.'+ext});
      }catch(e){console.error('audio mixdown job',job.id,e);await finishJob(job.id,'failed',0,{error:e.message});}
      finally{for(const t of temps)await fs.rm(t.dir,{recursive:true,force:true}).catch(()=>{});}
    })();
  }catch(e){console.error('audio mixdown',e);res.status(500).json({error:'AUDIO_MIXDOWN_JOB_FAILED'});}
});

app.post('/jobs/ai/enhance',auth,requireDb,requireStorage,async(req,res)=>{
  req.body={assetId:req.body?.assetId,enhancement:{...(req.body?.enhancement||{}),ai:true}};
  const asset=(await pool.query('select * from assets where id=$1 and owner_id=$2 and status=$3',[req.body.assetId,req.user.sub,'ready'])).rows[0];
  if(!asset)return res.status(404).json({error:'ASSET_NOT_READY'});
  const job=await createJob(req.user.sub,'ai_enhance',req.body);
  res.status(202).json({id:job.id,status:job.status,progress:0});
  (async()=>{
    let tmp;
    try {
      await pool.query('update processing_jobs set status=$1,progress=$2,updated_at=now() where id=$3',['running',5,job.id]);
      tmp=await downloadAssetToTemp(asset);
      const output=tmp.dir+'/enhanced.mp4';
      const e=req.body.enhancement||{};
      const filters=['hqdn3d=1.2:1.2:6:6','unsharp=5:5:0.6:5:5:0'];
      if(e.lighting) filters.push('eq=brightness=0.04:gamma=1.05');
      await runFfmpeg(['-i',tmp.input,'-vf',filters.join(','),'-c:v','libx264','-preset','veryfast','-crf','19','-c:a','aac','-b:a','192k',output],job.id);
      const key='users/'+req.user.sub+'/outputs/'+job.id+'/enhanced.mp4';
      await s3.send(new PutObjectCommand({Bucket:process.env.S3_BUCKET,Key:key,Body:await fs.readFile(output),ContentType:'video/mp4'}));
      await finishJob(job.id,'completed',100,{key,mimeType:'video/mp4',name:'CreatorOS-Enhanced-'+job.id+'.mp4'});
    } catch(e){console.error('AI job',job.id,e);await finishJob(job.id,'failed',0,{error:e.message});}
    finally{if(tmp)await fs.rm(tmp.dir,{recursive:true,force:true}).catch(()=>{});}
  })();
});

app.get('/jobs/:id',auth,requireDb,requireStorage,async(req,res)=>{
  const j=(await pool.query('select * from processing_jobs where id=$1 and owner_id=$2',[req.params.id,req.user.sub])).rows[0];
  if(!j)return res.status(404).json({error:'JOB_NOT_FOUND'});
  let downloadUrl=null;
  if(j.status==='completed' && j.output?.key) downloadUrl=await getSignedUrl(s3,new GetObjectCommand({Bucket:process.env.S3_BUCKET,Key:j.output.key}),{expiresIn:DOWNLOAD_TTL});
  res.json({...j,downloadUrl});
});
app.delete('/jobs/:id',auth,requireDb,async(req,res)=>{
  const j=(await pool.query('select * from processing_jobs where id=$1 and owner_id=$2',[req.params.id,req.user.sub])).rows[0];
  if(!j)return res.status(404).json({error:'JOB_NOT_FOUND'});
  const running=activeJobs.get(j.id);
  if(running?.process) running.process.kill('SIGTERM');
  await pool.query("update processing_jobs set status='cancelled',updated_at=now() where id=$1 and owner_id=$2 and status in ('queued','running')",[j.id,req.user.sub]);
  activeJobs.delete(j.id);
  res.json({ok:true,id:j.id,status:'cancelled'});
});

app.get('/billing/entitlement',auth,requireDb,async(req,res)=>{const u=(await pool.query('select plan,stripe_subscription_id from users where id=$1',[req.user.sub])).rows[0];res.json({plan:u?.plan||'free',active:!!u?.stripe_subscription_id||u?.plan==='free'});});
app.post('/billing/checkout-session',auth,requireDb,async(req,res)=>{const priceId=process.env.STRIPE_PRO_PRICE_ID;if(!stripe||!priceId)return res.status(503).json({error:'PAYMENT_PROVIDER_NOT_CONFIGURED',provider:'stripe'});try{const u=(await pool.query('select id,email,name,stripe_customer_id from users where id=$1',[req.user.sub])).rows[0];let customer=u.stripe_customer_id;if(!customer){const c=await stripe.customers.create({email:u.email,name:u.name,metadata:{userId:u.id}});customer=c.id;await pool.query('update users set stripe_customer_id=$1,updated_at=now() where id=$2',[customer,u.id]);}const session=await stripe.checkout.sessions.create({mode:'subscription',customer,line_items:[{price:priceId,quantity:1}],success_url:process.env.BILLING_SUCCESS_URL,cancel_url:process.env.BILLING_CANCEL_URL,client_reference_id:req.user.sub,metadata:{userId:req.user.sub,product:'creatoros-pro'},subscription_data:{metadata:{userId:req.user.sub}}},{idempotencyKey:req.headers['idempotency-key']||undefined});res.status(201).json({provider:'stripe',checkoutUrl:session.url,sessionId:session.id});}catch(e){console.error(e);res.status(500).json({error:'CHECKOUT_FAILED'});}});

app.use((err,req,res,next)=>{console.error(err);if(res.headersSent)return next(err);res.status(500).json({error:'INTERNAL_SERVER_ERROR'});});

async function ensureSchema(){
  if(!pool)return;
  const schema=readFileSync(new URL('./schema-v63.sql',import.meta.url),'utf8');
  await pool.query(schema);
  await pool.query(`create table if not exists share_links (id uuid primary key default gen_random_uuid(), token text unique not null, owner_id uuid not null references users(id) on delete cascade, asset_id uuid references assets(id) on delete cascade, expires_at timestamptz not null, revoked_at timestamptz, created_at timestamptz not null default now()); create index if not exists share_links_token_idx on share_links(token);`);
  console.log('CreatorOS database schema ready.');
}

ensureSchema()
  .then(()=>app.listen(PORT,()=>console.log(`CreatorOS production web+API listening on ${PORT}`)))
  .catch(error=>{console.error('Database schema initialization failed',error);process.exit(1);});
