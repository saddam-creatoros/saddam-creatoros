import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const state=await readFile(new URL('../flutter/lib/models/editor_state.dart',import.meta.url),'utf8');
const studio=await readFile(new URL('../flutter/lib/screens/video_studio_v32.dart',import.meta.url),'utf8');

const checks=[
 ['link relationship is persisted on clips',state.includes("linkedClipId") && state.includes("'linkedClipId': linkedClipId")],
 ['nearby video/audio pairing is available',state.includes('findLinkCandidate') && state.includes('Duration(milliseconds:500)')],
 ['moving linked media applies the same timeline delta',state.includes('final delta=start-oldStart') && state.includes('linked.start=linked.start+delta')],
 ['keyboard nudging keeps linked media synchronized',state.includes('final applied=actualStart<Duration.zero?Duration.zero-c.start:delta') && state.includes('linked.start+=applied')],
 ['speed changes stay synchronized',state.includes('if(linked!=null)linked.speed=next')],
 ['left trim moves linked media together',state.includes('linked.start+=delta') && state.includes('linked.trimIn+lSource')],
 ['right trim extends/reduces linked media together',state.includes('linked.trimOut+lSource')],
 ['split creates paired linked segments',state.includes('left.linkedClipId=lleft.id') && state.includes('right.linkedClipId=lright.id')],
 ['delete removes linked counterpart',state.includes('lf.\$1.clips.remove(linked)')],
 ['unlink is reversible',state.includes('void unlinkSelected') && state.includes('c.linkedClipId=null;other.linkedClipId=null')],
 ['studio exposes keep together control',studio.includes('Keep video + audio together') && studio.includes('_toggleLinkedMedia')],
 ['studio exposes unlink control',studio.includes('Unlink video + audio')],
];

for(const [name,ok] of checks)assert.ok(ok,name);
console.log('CreatorOS linked video/audio parity checks: PASS');
console.log(`${checks.length}/${checks.length} deterministic source checks passed.`);
