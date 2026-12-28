# CreatorOS V32 — Professional Video Studio Standard

V32 treats Video Studio as a standalone professional module before Creative Suite integration.

## Editing
- Multi-track video/audio/text/overlay timeline
- Precise playhead
- Trim handles
- Split at playhead
- Ripple editing foundation
- Snapping
- Clip speed 0.25x–4x
- Mute/unmute
- Linked clip model
- Undo/redo

## Preview
- Real local video playback using Flutter `video_player`
- Play/pause
- ±10 second seek
- Timeline playhead synchronization while previewing
- Safe-area overlay

## Creative controls
- Transform
- Opacity
- Rotation
- Brightness / contrast / saturation
- Blend modes in underlying editor model
- Transitions
- Keyframe model
- Captions/text track
- AI tool entry point

## Media
- Real video import
- Real audio import
- Server upload
- FFmpeg render service
- Render progress polling
- MP4 output

## Export UX
- 720p / 1080p / 4K selection
- 24 / 30 / 60 FPS selection
- Standard / High / Ultra quality selection

## Architecture
Flutter UI → Render API → upload → FFmpeg render service → output MP4.

V32 intentionally does not claim GPU AI enhancement or every codec/effect is implemented. Those are separate production workers to be connected after the core editor is stable.
