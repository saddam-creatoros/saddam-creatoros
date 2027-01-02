import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const backend = await readFile(new URL('./production-server.mjs', import.meta.url), 'utf8');
const studio = await readFile(new URL('../flutter/lib/screens/audio_studio_v57.dart', import.meta.url), 'utf8');

const checks = [
  ['clip speed uses atempo', backend.includes('projectAtempo(speed).join')],
  ['clip fades are duration-clamped', backend.includes('Math.min(10,clipDuration,Number(c.fadeIn))') && backend.includes('const fadeOut=Math.min(10,clipDuration,Number(c.fadeOut))')],
  ['three-band EQ mapping exists', backend.includes('equalizer=f=120:t=q:w=1:g=') && backend.includes('equalizer=f=1000:t=q:w=1:g=') && backend.includes('equalizer=f=8000:t=q:w=1:g=')],
  ['compression mapping uses real parameters', backend.includes('c.compressorThreshold') && backend.includes('c.compressorRatio') && backend.includes('c.compressorAttack') && backend.includes('c.compressorRelease') && backend.includes('c.compressorMakeup') && backend.includes('acompressor=threshold=') && backend.includes(':makeup=')],
  ['gate mapping uses real parameters', backend.includes('c.gateThreshold') && backend.includes('c.gateRange') && backend.includes('c.gateRatio') && backend.includes('c.gateAttack') && backend.includes('c.gateRelease') && backend.includes('agate=threshold=') && backend.includes(':range=')],
  ['legacy dynamics fallback remains', backend.includes('(-18-comp*18)') && backend.includes('(-60+gate*35)') && studio.includes('_legacyCompressorThreshold') && studio.includes('_legacyGateThreshold')],
  ['advanced dynamics UI is exposed', studio.includes('Advanced Dynamics') && studio.includes('Comp Threshold') && studio.includes('Gate Threshold')],
  ['clip limiter mapping exists', backend.includes('alimiter=limit=')],
  ['room reverb uses persisted parameters', backend.includes('c.reverbPreDelay') && backend.includes('c.reverbDecay') && backend.includes('c.reverbMix') && backend.includes('aecho=1:') && studio.includes('Advanced Reverb') && studio.includes('Pre-delay (ms)')],
  ['voice ducking sidechain exists', backend.includes('sidechaincompress=threshold=0.1')],
  ['master limiter exists', backend.includes('[mastergain]alimiter=')],
  ['loudness normalization exists', backend.includes('[masterlimited]loudnorm=')],
  ['deterministic stereo output exists', backend.includes('aformat=sample_rates=48000:channel_layouts=stereo[aoutready]')],
  ['WAV output is PCM 48 kHz', backend.includes("'pcm_s16le','-ar','48000'")],
  ['MP3 output is 320 kbps', backend.includes("'libmp3lame','-b:a','320k'")],
  ['M4A output is explicit MP4/AAC', backend.includes("'-f','mp4','-c:a','aac','-b:a','256k'")],
  ['studio exposes three-band EQ labels', studio.includes('EQ Low • 120 Hz') && studio.includes('EQ Mid • 1 kHz') && studio.includes('EQ High • 8 kHz')],
  ['studio exposes honest room/echo label', studio.includes("Room / Echo")],
  ['studio project schema is V57', studio.includes("const data={'version':57") && studio.includes("'version':57")),
];

for (const [name, ok] of checks) assert.ok(ok, name);
console.log('CreatorOS audio mixdown parity checks: PASS');
console.log(`${checks.length}/${checks.length} deterministic source checks passed.`);
