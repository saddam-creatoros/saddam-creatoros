# CreatorOS V9 — Professional Timeline Interaction

V9 upgrades the V8 timeline foundation into an interaction-ready editing model.

## Added
- Precise delta-based clip repositioning mapped to timeline time.
- Left/right trim handles.
- Playhead line with drag control.
- Ruler click-to-seek.
- Snapping to playhead and nearby clip edges.
- Timeline zoom control.
- Ripple-edit mode foundation.
- Linked audio/video clip IDs in the data model.
- Adjustable track height.
- Persistent project JSON serialization/deserialization.
- 100-step snapshot undo/redo history.
- Split at playhead rather than fixed center.
- Four track types: Video, Audio, Text/Captions, Overlay.

## Next
V10 should connect the timeline model to real media assets and a render graph: source files -> trim/speed/position -> audio mixing -> captions/overlays -> FFmpeg export.
