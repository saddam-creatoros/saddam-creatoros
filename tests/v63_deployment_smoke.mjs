import fs from 'node:fs';
import path from 'node:path';
const required = [
  'render-service/Dockerfile',
  'render-service/production-server.mjs',
  'render-service/schema-v63.sql',
  'render-service/minio-cors.json',
  'render-service/.env.v63.docker.example',
  'docker-compose.v63.yml',
  'flutter/lib/services/production_api_v63.dart',
  'V63_DEPLOYMENT.md'
];
for (const f of required) {
  if (!fs.existsSync(path.resolve(f))) throw new Error(`Missing ${f}`);
}
const pkg=JSON.parse(fs.readFileSync('render-service/package.json','utf8'));
for (const dep of ['pg','@aws-sdk/client-s3','@aws-sdk/s3-request-presigner','stripe']) if(!pkg.dependencies[dep]) throw new Error(`Missing dependency ${dep}`);
const server=fs.readFileSync('render-service/production-server.mjs','utf8');
for (const marker of ["getSignedUrl",'/storage/presign','/storage/assets/:id/complete','/billing/webhook']) if(!server.includes(marker)) throw new Error(`Missing ${marker}`);
console.log('V63 deployment smoke: PASS');
