import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';

const dir = mkdtempSync(join(tmpdir(), 'creatoros-audio-mastering-'));
const ffmpeg = process.env.FFMPEG_BIN || 'ffmpeg';
const ffprobe = process.env.FFPROBE_BIN || 'ffprobe';

function run(bin, args) {
  return execFileSync(bin, args, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
}

function probe(path) {
  return JSON.parse(run(ffprobe, [
    '-v', 'error',
    '-show_entries', 'stream=codec_name,sample_rate,channels,bit_rate',
    '-of', 'json',
    path,
  ])).streams[0];
}

function measure(path) {
  const proc = spawnSync(ffmpeg, [
    '-hide_banner', '-nostats', '-i', path,
    '-filter_complex', 'ebur128=peak=true',
    '-f', 'null', '-',
  ], { encoding: 'utf8' });
  assert.equal(proc.status, 0, proc.stderr);
  const out = String(proc.stderr || '') + String(proc.stdout || '');
  const integratedMatches = [...out.matchAll(/I:\s+(-?\d+(?:\.\d+)?)\s+LUFS/g)];
  const integrated = integratedMatches.length ? integratedMatches[integratedMatches.length - 1] : null;
  const truePeakMatches = [...out.matchAll(/Peak:\s+(-?\d+(?:\.\d+)?)\s+dBFS/g)];
  const truePeakMatch = truePeakMatches.length ? truePeakMatches[truePeakMatches.length - 1] : null;
  return {
    lufs: integrated ? Number(integrated[1]) : null,
    truePeak: truePeakMatch ? Number(truePeakMatch[1]) : null,
  };
}

try {
  const source = join(dir, 'source.wav');
  const masteredWav = join(dir, 'mastered.wav');
  const masteredMp3 = join(dir, 'mastered.mp3');
  const masteredM4a = join(dir, 'mastered.m4a');

  run(ffmpeg, [
    '-hide_banner', '-loglevel', 'error',
    '-f', 'lavfi', '-i', 'sine=frequency=997:sample_rate=48000:duration=20',
    '-filter_complex', 'volume=1.8[a];[a]aformat=sample_rates=48000:channel_layouts=stereo[out]',
    '-map', '[out]', '-c:a', 'pcm_s16le', source,
  ]);

  const masteredFilter =
    'loudnorm=I=-14:TP=-1:LRA=11[aoutnorm];' +
    '[aoutnorm]alimiter=limit=0.891251:level_in=1:level_out=1:attack=9.25:release=75.5:level=disabled:latency=1[aoutlimited];' +
    '[aoutlimited]aformat=sample_rates=48000:channel_layouts=stereo[aoutready]';

  for (const [output, codecArgs] of [
    [masteredWav, ['-c:a', 'pcm_s16le', '-ar', '48000']],
    [masteredMp3, ['-c:a', 'libmp3lame', '-b:a', '320k']],
    [masteredM4a, ['-f', 'mp4', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart']],
  ]) {
    run(ffmpeg, [
      '-hide_banner', '-loglevel', 'error', '-i', source,
      '-filter_complex', masteredFilter, '-map', '[aoutready]',
      ...codecArgs, output,
    ]);
  }

  const wav = probe(masteredWav);
  const mp3 = probe(masteredMp3);
  const m4a = probe(masteredM4a);

  assert.equal(wav.codec_name, 'pcm_s16le');
  assert.equal(Number(wav.sample_rate), 48000);
  assert.equal(Number(wav.channels), 2);

  assert.equal(mp3.codec_name, 'mp3');
  assert.equal(Number(mp3.sample_rate), 48000);
  assert.equal(Number(mp3.channels), 2);
  assert.ok(Number(mp3.bit_rate) >= 300000);

  assert.equal(m4a.codec_name, 'aac');
  assert.equal(Number(m4a.sample_rate), 48000);
  assert.equal(Number(m4a.channels), 2);

  const measurement = measure(masteredWav);
  assert.ok(measurement.lufs !== null, 'LUFS measurement missing');
  assert.ok(measurement.truePeak !== null, 'true peak measurement missing');
  assert.ok(Math.abs(measurement.lufs + 14) <= 1.0, `LUFS outside QA tolerance: ${measurement.lufs}`);
  assert.ok(measurement.truePeak <= -0.8, `true peak exceeded QA ceiling: ${measurement.truePeak} dBFS`);

  console.log('CreatorOS runtime audio mastering QA: PASS');
  console.log(JSON.stringify({ wav, mp3, m4a, measurement }));
} finally {
  rmSync(dir, { recursive: true, force: true });
}
