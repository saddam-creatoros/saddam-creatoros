import assert from 'node:assert/strict';
const base=process.env.MVP_URL||'http://localhost:8095';
const health=await fetch(`${base}/health`); assert.equal(health.status,200); const h=await health.json(); assert.equal(h.ok,true); assert.equal(h.version,'59');
const email=`smoke-${Date.now()}@creatoros.local`;
const reg=await fetch(`${base}/auth/register`,{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({email,password:'CreatorOS!59',name:'Smoke Test'})}); assert.equal(reg.status,201); const r=await reg.json(); assert.ok(r.token);
const me=await fetch(`${base}/auth/me`,{headers:{authorization:`Bearer ${r.token}`}}); assert.equal(me.status,200); const u=await me.json(); assert.equal(u.email,email);
const ent=await fetch(`${base}/billing/entitlement`,{headers:{authorization:`Bearer ${r.token}`}}); assert.equal(ent.status,200);
console.log('CreatorOS V59 MVP smoke test: PASS');
