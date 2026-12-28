import express from 'express';
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';

const app = express();
const port = Number(process.env.PORT || 8092);
const root = path.resolve('./data-collaboration');
fs.mkdirSync(root, { recursive: true });
app.use(express.json({ limit: '8mb' }));
app.use((req,res,next)=>{
  res.setHeader('Access-Control-Allow-Origin','*');
  res.setHeader('Access-Control-Allow-Headers','Content-Type, If-Match');
  res.setHeader('Access-Control-Allow-Methods','GET,POST,PUT,DELETE,OPTIONS');
  if(req.method==='OPTIONS') return res.sendStatus(204);
  next();
});

const sessions = new Map();
const subscribers = new Map();
const presence = new Map();
const roles = new Set(['Owner','Editor','Commenter','Viewer']);

function broadcast(id,event){
  for(const res of (subscribers.get(id)||[])) res.write(`data: ${JSON.stringify(event)}\n\n`);
}
function persist(s){ fs.writeFileSync(path.join(root,`${s.id}.json`),JSON.stringify(s,null,2)); }
function cleanSession(body){
  const now=new Date().toISOString();
  return {id:body.id||crypto.randomUUID(),name:body.name||'Untitled Audio Session',projectName:body.projectName||'Untitled Audio Project',owner:body.owner||'You',version:Number(body.version)||1,updatedAt:now,createdAt:body.createdAt||now,collaborators:Array.isArray(body.collaborators)?body.collaborators:[],comments:Array.isArray(body.comments)?body.comments:[],snapshots:Array.isArray(body.snapshots)?body.snapshots:[],project:body.project||{}};
}
function actorRole(s, actor){
  if(!actor) return 'Viewer';
  if(actor===s.owner) return 'Owner';
  const c=s.collaborators.find(x=>String(x.name).toLowerCase()===String(actor).toLowerCase());
  return c && roles.has(c.role) ? c.role : 'Viewer';
}
function canWrite(role){ return role==='Owner'||role==='Editor'; }
function canComment(role){ return canWrite(role)||role==='Commenter'; }
function conflict(res,s){ return res.status(409).json({error:'Version conflict',serverVersion:s.version,session:s}); }
for(const f of fs.readdirSync(root).filter(x=>x.endsWith('.json'))){try{const d=JSON.parse(fs.readFileSync(path.join(root,f),'utf8'));sessions.set(d.id,d);}catch{}}

app.get('/health',(req,res)=>res.json({ok:true,service:'CreatorOS V56 Collaboration Control Plane',sessions:sessions.size,liveSessions:subscribers.size,presenceSessions:presence.size}));
app.post('/sessions',(req,res)=>{const s=cleanSession(req.body||{});if(sessions.has(s.id))return res.status(409).json({error:'Session already exists'});sessions.set(s.id,s);persist(s);broadcast(s.id,{type:'session_created',session:s});res.status(201).json(s);});
app.get('/sessions/:id',(req,res)=>{const s=sessions.get(req.params.id);if(!s)return res.status(404).json({error:'Session not found'});res.json(s);});
app.put('/sessions/:id',(req,res)=>{
  const s=sessions.get(req.params.id); if(!s)return res.status(404).json({error:'Session not found'});
  const actor=String(req.body?.actor||req.header('X-Creator-Actor')||''); const role=actorRole(s,actor);
  if(!canWrite(role)) return res.status(403).json({error:'Write access required',role});
  const expected=Number(req.header('If-Match')); if(Number.isFinite(expected)&&expected!==s.version)return conflict(res,s);
  const patch={...(req.body||{})}; delete patch.actor;
  const next={...s,...patch,id:s.id,version:s.version+1,updatedAt:new Date().toISOString()}; sessions.set(s.id,next); persist(next);
  broadcast(s.id,{type:'session_updated',session:next,actor,role}); res.json(next);
});
app.post('/sessions/:id/comments',(req,res)=>{
  const s=sessions.get(req.params.id); if(!s)return res.status(404).json({error:'Session not found'});
  const actor=String(req.body?.author||req.header('X-Creator-Actor')||''); const role=actorRole(s,actor); if(!canComment(role))return res.status(403).json({error:'Comment access required',role});
  const c={id:crypto.randomUUID(),createdAt:new Date().toISOString(),...req.body,author:actor||req.body?.author||'Unknown'}; s.comments.push(c); s.version++; s.updatedAt=new Date().toISOString(); persist(s);
  res.status(201).json({comment:c,version:s.version}); broadcast(s.id,{type:'comment_added',comment:c,session:s,actor,role});
});
app.post('/sessions/:id/snapshots',(req,res)=>{
  const s=sessions.get(req.params.id); if(!s)return res.status(404).json({error:'Session not found'});
  const actor=String(req.body?.actor||req.header('X-Creator-Actor')||''); const role=actorRole(s,actor); if(!canWrite(role))return res.status(403).json({error:'Write access required',role});
  const snap={id:crypto.randomUUID(),createdAt:new Date().toISOString(),...req.body}; delete snap.actor; s.snapshots.push(snap); s.version++; s.updatedAt=new Date().toISOString(); persist(s);
  res.status(201).json({snapshot:snap,version:s.version}); broadcast(s.id,{type:'snapshot_added',snapshot:snap,session:s,actor,role});
});

app.post('/sessions/:id/presence',(req,res)=>{
  const s=sessions.get(req.params.id); if(!s)return res.status(404).json({error:'Session not found'});
  const actor=String(req.body?.actor||''); if(!actor)return res.status(400).json({error:'actor is required'});
  const entry={actor,role:actorRole(s,actor),status:req.body?.status||'online',playhead:Number(req.body?.playhead)||0,selectedTrack:Number(req.body?.selectedTrack)||0,selectedClip:Number(req.body?.selectedClip)||-1,updatedAt:new Date().toISOString()};
  const map=presence.get(s.id)||new Map(); map.set(actor,entry); presence.set(s.id,map); broadcast(s.id,{type:'presence_updated',presence:entry,online:[...map.values()]}); res.json({presence:entry,online:[...map.values()]});
});
app.delete('/sessions/:id/presence/:actor',(req,res)=>{const s=sessions.get(req.params.id);if(!s)return res.status(404).json({error:'Session not found'});const actor=decodeURIComponent(req.params.actor);const map=presence.get(s.id)||new Map();map.delete(actor);if(map.size)presence.set(s.id,map);else presence.delete(s.id);broadcast(s.id,{type:'presence_left',actor,online:[...map.values()]});res.json({ok:true,online:[...map.values()]});});
app.get('/sessions/:id/presence',(req,res)=>{if(!sessions.has(req.params.id))return res.status(404).json({error:'Session not found'});res.json({online:[...(presence.get(req.params.id)||new Map()).values()]});});

app.get('/sessions/:id/events',(req,res)=>{
  const s=sessions.get(req.params.id); if(!s)return res.status(404).end();
  res.writeHead(200,{'Content-Type':'text/event-stream','Cache-Control':'no-cache','Connection':'keep-alive','Access-Control-Allow-Origin':'*'});
  res.write(`data: ${JSON.stringify({type:'connected',session:{id:s.id,version:s.version}})}\n\n`);
  const set=subscribers.get(s.id)||new Set(); set.add(res); subscribers.set(s.id,set);
  req.on('close',()=>{set.delete(res);if(!set.size)subscribers.delete(s.id);});
});
app.get('/sessions/:id/manifest',(req,res)=>{const s=sessions.get(req.params.id);if(!s)return res.status(404).json({error:'Session not found'});res.json({creatoros:'CreatorOS',schema:'V56',exportedAt:new Date().toISOString(),online:[...(presence.get(s.id)||new Map()).values()],...s});});

app.listen(port,()=>console.log(`CreatorOS V56 collaboration server listening on ${port}`));
