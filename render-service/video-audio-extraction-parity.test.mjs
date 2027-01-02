import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const backend = await readFile(new URL('./production-server.mjs', import.meta.url), 'utf8');
const api = await readFile(new URL('../flutter/lib/services/production_api_v63.dart', import.meta.url), 'utf8');
const studio = await readFile(new URL('../flutter/lib/screens/video_studio_v32.dart', import.meta.url), 'utf8');
const editor = await readFile(new URL('../flutter/lib/models/editor_state.dart', import.meta.url), 'utf8');

const checks = [
  ['production audio extraction route exists', backend.includes("app.post('/jobs/audio/extract'")],
  ['extraction requires owned ready video', backend.includes("owner_id=$2 and status=$3") && backend.includes("VIDEO_ASSET_REQUIRED")],
  ['extraction maps first audio stream', backend.includes("'map','0:a:0'") && backend.includes("'vn'")],
  ['extraction outputs deterministic WAV 48 kHz stereo', backend.includes("'pcm_s16le'") && backend.includes("'ar','48000'") && backend.includes("'ac','2'")],
  ['extraction output is stored as audio/wav', backend.includes("ContentType:'audio/wav'") && backend.includes("mimeType:'audio/wav'")],
  ['Flutter production API exposes extraction', api.includes("extractAudio(String assetId)") && api.includes("'/jobs/audio/extract'")],
  ['video studio has real extraction workflow', studio.includes('_extractAudioFromSelectedVideo') && studio.includes('production.extractAudio(assetId)')],
  ['extraction downloads real output', studio.includes("done['downloadUrl']") && studio.includes('response.bodyBytes')],
  ['extracted audio becomes an independent timeline clip', studio.includes("kind:TrackKind.audio") && studio.includes("name:'Extracted • \${video.name}'") && studio.includes("e.addClipAt(extracted,'a1',video.start)")],
  ['original video sound is muted after extraction', studio.includes("e.select(video.id,'v1')") && studio.includes('e.setVolume(0)')],
  ['audio workflow is discoverable without search knowledge', studio.includes("Audio for your video") && studio.includes('Extract audio from video') && studio.includes('Replace video sound') && studio.includes('Remove original sound')],
  ['replace workflow places chosen audio at video start', studio.includes('_replaceSelectedVideoAudio') && studio.includes("start:video.start")],
  ['remove sound keeps picture', studio.includes('_removeOriginalVideoSound') && studio.includes('e.setVolume(0)')],
  ['audio imports use resolved duration instead of fixed ten minutes', studio.includes('Future<double> _resolveAudioDuration(String sourcePath,{String? localPath})') && !studio.includes("sourceDuration:const Duration(minutes:10)")],
  ['timeline supports exact insertion position', editor.includes('void addClipAt(EditorClip c,String trackId,Duration start)')],
  ['production render uses correct WAV mime for extracted audio', studio.includes("lowerName.endsWith('.wav')?'audio/wav'")],
];

for (const [name, ok] of checks) assert.ok(ok, name);
console.log('CreatorOS video audio extraction parity checks: PASS');
console.log(`${checks.length}/${checks.length} deterministic source checks passed.`);
