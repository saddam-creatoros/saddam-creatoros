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
  ['master gain is bounded', backend.includes("Math.max(0,Math.min(2,Number(body.masterGain??1)))")],
  ['master limiter is driven by response timing', backend.includes('const limiterResponse=Math.max(0,Math.min(1,Number(body.masterLimiter??.15)))') && backend.includes('const attack=(10-(limiterResponse*5)).toFixed(2)') && backend.includes('const release=(80-(limiterResponse*30)).toFixed(2)')],
  ['loudness normalization precedes final limiter', backend.indexOf("[mastergain]loudnorm=") >= 0 && backend.indexOf("[aoutnorm]alimiter=") > backend.indexOf("[mastergain]loudnorm=")],
  ['true peak ceiling is converted from dBTP', backend.includes('Math.pow(10,targetTruePeak/20)') && backend.includes('limit='+peakLimit.toFixed(6))],
  ['limiter cannot renormalize back to 0 dB', backend.includes(':level=disabled:latency=1[aoutlimited]')],
  ['mastering bypass is explicit', backend.includes("}else filters.push('[mastergain]anull[aoutfinal]')")],
  ['loudness targets are bounded', backend.includes('Math.max(-24,Math.min(-8,Number(body.targetLufs??-14)))') && backend.includes('Math.max(-3,Math.min(0,Number(body.targetTruePeak??-1)))')],
  ['deterministic stereo output exists', backend.includes('aformat=sample_rates=48000:channel_layouts=stereo[aoutready]')],
  ['WAV output is PCM 48 kHz', backend.includes("'pcm_s16le','-ar','48000'")],
  ['MP3 output is 320 kbps', backend.includes("'libmp3lame','-b:a','320k'")],
  ['M4A output is explicit MP4/AAC', backend.includes("'-f','mp4','-c:a','aac','-b:a','256k'")],
  ['studio exposes three-band EQ labels', studio.includes('EQ Low • 120 Hz') && studio.includes('EQ Mid • 1 kHz') && studio.includes('EQ High • 8 kHz')],
  ['studio exposes honest room/echo label', studio.includes("Room / Echo")],
  ['studio project schema is V57', studio.includes("const data={'version':57") && studio.includes("'version':57")],
  ['studio exposes honest limiter response control', studio.includes("_slider('Limiter Response',masterLimiter,0,1") && studio.includes('True Peak Ceiling remains the actual output ceiling.')],
  ['imported audio duration is resolved before timeline insertion', studio.includes('Future<double> _resolveAudioDuration(String sourcePath)') && studio.includes('trimOut:duration') && studio.includes("status='Imported \\${f.name} • \\${duration.toStringAsFixed(1)}s'" )],
];

for (const [name, ok] of checks) assert.ok(ok, name);
console.log('CreatorOS audio mixdown parity checks: PASS');
console.log(`${checks.length}/${checks.length} deterministic source checks passed.`);
