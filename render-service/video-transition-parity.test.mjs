import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const state=await readFile(new URL('../flutter/lib/models/editor_state.dart',import.meta.url),'utf8');
const studio=await readFile(new URL('../flutter/lib/screens/video_studio_v32.dart',import.meta.url),'utf8');
const legacy=await readFile(new URL('./server.mjs',import.meta.url),'utf8');
const production=await readFile(new URL('./production-server.mjs',import.meta.url),'utf8');

const checks=[
 ['transition durations exist in editor state',state.includes('transitionInDuration')&&state.includes('transitionOutDuration')],
 ['transition durations persist in JSON',state.includes("'transitionInDuration': transitionInDuration")&&state.includes("'transitionOutDuration': transitionOutDuration")],
 ['transition duration setters are bounded',state.includes('setTransitionInDuration')&&state.includes('setTransitionOutDuration')&&state.includes('.clamp(.05,2)')],
 ['UI only exposes verified fade transitions',studio.includes("const['none','fade']")&&!studio.includes("const['none','fade','slide','zoom','wipe','dip_to_black']")],
 ['UI exposes editable in/out duration',studio.includes('In duration')&&studio.includes('Out duration')],
 ['legacy renderer reads in duration',legacy.includes('c.transitionInDuration??.35')],
 ['legacy renderer reads out duration',legacy.includes('c.transitionOutDuration??.35')],
 ['production renderer reads in duration',production.includes('c.transitionInDuration??.35')],
 ['production renderer reads out duration',production.includes('c.transitionOutDuration??.35')],
];

for(const [name,ok] of checks) assert.ok(ok,name);
console.log('CreatorOS transition parity checks: PASS');
console.log(`${checks.length}/${checks.length} deterministic source checks passed.`);
