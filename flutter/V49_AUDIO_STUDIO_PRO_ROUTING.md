# CreatorOS V49 — Professional Audio Routing

V49 upgrades the Audio Studio from automation/effects into a bus-based mixing workflow.

## New
- Master / Voice / Music / SFX buses
- Per-track bus assignment
- Per-track voice ducking amount
- Real FFmpeg sidechain compression for Music against Voice when ducking is enabled
- Bus-level mixdown before Master Bus processing
- Existing automation, effects rack, waveform extraction, recording, analysis, master gain, limiter and LUFS workflow retained
- Project schema V49
- Creator Hub routes to Audio Studio V49

## Mix flow
Tracks → Bus Routing → Voice Ducking → Bus Mix → Master Gain/Limiter/LUFS → Export

## Validation
- `node --check render-service/audio-server.mjs` passes.
- ZIP integrity should be verified before delivery.
- Flutter SDK is not available in this environment, so Flutter analyze/build cannot be claimed.
