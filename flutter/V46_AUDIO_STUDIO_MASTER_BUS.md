# CreatorOS V46 — Audio Studio Master Bus & Loudness

V46 builds on V45 and adds a mastering-oriented final bus.

## Added
- Master Gain
- Master Limiter
- Target LUFS control
- Server-side FFmpeg master processing during mixdown
- Selected-clip audio analysis endpoint (peak/RMS)
- Analysis UI in the Inspector
- V46 project schema with master settings persisted
- Creator Hub now opens `AudioStudioV46`

## Render path
Tracks -> clip processing -> timeline delay -> AMIX -> Master Gain -> Master Limiter -> Loudness normalization -> WAV/MP3/M4A.

## Validation
- Node `--check` passes for `render-service/audio-server.mjs`.
- ZIP integrity verified.
- Flutter SDK is not installed in the build environment, so Flutter analyze/build was not run.
