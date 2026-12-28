# CreatorOS V33 — Professional Video Studio Standard

V33 hardens Video Studio before Creative Suite integration.

## Timeline
- Multi-track video/audio/text/overlay timeline
- Precise playhead and zoom controls
- Trim handles and split-at-playhead
- Snap ON/OFF
- Ripple editing ON/OFF
- Clip movement and track selection
- Undo/redo snapshot history
- Track locking/visibility model

## Media & preview
- Local video import and playback
- Audio import
- Safe-area preview
- Playback seek ±10 seconds
- Timeline/playhead synchronization

## Creative controls
- Speed 0.25x–4x
- Transform, opacity, rotation
- Brightness/contrast/saturation
- Clip volume and mute
- Transitions
- Captions/text clips
- Keyframe data model
- AI tools entry point

## Render/export
- MP4 output
- 720p / 1080p / 4K
- 24 / 30 / 60 FPS
- Standard / High / Ultra quality
- Render service now consumes resolution, FPS, quality and clip volume settings
- H.264 + AAC + faststart output

## Architecture
Flutter UI → upload API → FFmpeg render service → MP4 output.

V33 does not claim that every AI/GPU effect is already implemented. Those remain separate workers to be integrated after the deterministic editor/render core is stable.
