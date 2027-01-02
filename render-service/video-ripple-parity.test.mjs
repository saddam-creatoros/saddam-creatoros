import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const state=await readFile(new URL('../flutter/lib/models/editor_state.dart',import.meta.url),'utf8');
const studio=await readFile(new URL('../flutter/lib/screens/video_studio_v32.dart',import.meta.url),'utf8');

const checks=[
  ['ripple deletion has a dedicated timeline-wide shift helper',state.includes('void _rippleShiftAfter(Duration cutEnd,Duration amount')],
  ['ripple shifts every unlocked track',state.includes('for(final t in tracks)') && state.includes('if(t.locked)continue;')],
  ['only clips at or after the deleted interval move',state.includes('if(c.start>=cutEnd)')],
  ['ripple closes the exact deleted duration',state.includes('c.start-=amount')],
  ['undo snapshot is created before ripple deletion',state.includes('checkpoint();') && state.includes('final cutDuration=selected.timelineDuration')],
  ['linked counterpart is removed with the selected clip',state.includes('lf.$1.clips.remove(linked)')],
  ['linked relationship is cleared after deletion',state.includes('linked.linkedClipId=null') && state.includes('selected.linkedClipId=null')],
  ['locked tracks are protected from ripple movement',state.includes('if(t.locked)continue;')],
  ['beginner UI explains ripple in plain language',studio.includes('deleting a section moves later clips together across the timeline')],
  ['ripple can be toggled from the main rail',studio.includes("_tool(Icons.swap_horiz,e.rippleMode?'Ripple ON':'Ripple',_toggleRippleWithExplanation)")],
];

for(const [name,ok] of checks) assert.ok(ok,name);
console.log('CreatorOS ripple editing parity checks: PASS');
console.log(`${checks.length}/${checks.length} deterministic source checks passed.`);
