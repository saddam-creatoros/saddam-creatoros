import fs from 'node:fs';
import assert from 'node:assert/strict';
const required = [
  'render.yaml',
  'DEPLOYMENT_V64.md',
  'render-service/Dockerfile',
  'render-service/schema-v63.sql',
  'render-service/production-server.mjs',
  '.github/workflows/creatoros-ci.yml'
];
for (const f of required) assert.ok(fs.existsSync(f), `missing ${f}`);
const text = fs.readFileSync('render-service/production-server.mjs','utf8');
for (const needle of ["/storage/presign", "/storage/assets/:id/complete", "/storage/assets/:id/download", "/billing/webhook", "/ready"]) assert.ok(text.includes(needle), `missing route ${needle}`);
console.log('CreatorOS V64 deployment smoke: PASS');
