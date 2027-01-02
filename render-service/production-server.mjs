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

function runFfmpeg(args, jobId) {
  return new Promise((resolve, reject) => {
    const p = spawn('ffmpeg', ['-y', ...args], {stdio:['ignore','pipe','pipe']});
    let stderr='';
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
