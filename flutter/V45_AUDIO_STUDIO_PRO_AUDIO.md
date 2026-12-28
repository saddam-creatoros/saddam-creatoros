# CreatorOS V45 — Professional Audio Engine

V45 upgrades the V44 mixer into a stronger audio-editor foundation.

## New
- Real audio playback through `just_audio` rather than video_player.
- Server-extracted waveform peaks from the actual uploaded audio using FFmpeg PCM analysis.
- Waveforms are cached per clip and rendered in the timeline.
- Master preview shows the selected clip's actual waveform and a peak-monitor UI.
- Volume automation/keyframes are stored in project JSON and converted to an FFmpeg time-based volume expression during mixdown.
- Playback respects clip trim, speed, mute and volume.
- V45 project schema.
- V45 API waveform endpoint with source-path validation.

## Audio engine
`just_audio` 0.10.6 supports Android, iOS, macOS and web and provides file/URL playback, seeking, clip ranges, speed and volume controls.

## Waveform engine
The server decodes uploaded audio to mono 8 kHz PCM and calculates normalized peak buckets. This replaces the synthetic/random waveform used in earlier versions.

## Automation
Each clip can hold volume keyframes:
`[{"time": 0, "value": 1.0}, {"time": 2.0, "value": 0.4}]`
The render service creates a time-varying FFmpeg volume expression with linear interpolation between points.

## Verification
- Node syntax check: expected to pass with `node --check`.
- ZIP integrity: verified after packaging.
- Flutter build/analyze is not claimed because the environment does not include the Flutter SDK.
