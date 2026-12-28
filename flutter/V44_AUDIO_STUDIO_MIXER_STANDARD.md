# CreatorOS V44 — Professional Audio Studio: Multi-track Mixer + Recording

V44 upgrades Audio Studio from a single-clip processor into a real multi-track mixing workspace.

## Included
- Multi-track audio timeline
- Add tracks dynamically
- Per-track gain, pan, mute, solo and lock
- Multiple clips per track
- Clip positioning by timeline time
- Clip split/delete
- Clip volume, pan, speed and fades
- EQ, compressor, reverb, limiter and noise-gate parameters carried into mixdown
- Real FFmpeg multi-input mixdown using `amix` + per-clip delay
- WAV / MP3 / M4A mixdown
- Server upload endpoint for imported audio
- Voiceover recording foundation using `record` 7.2.0
- Project JSON schema V44
- Queue + cancellation
- User-selected export destination

## Recording
The `record` package currently supports Android, iOS, Linux, macOS, web and Windows. Native recordings are uploaded to the audio service and inserted into the selected track at the current playhead. Web capture is recognized separately because browser blob handling needs a web-specific byte/upload adapter before it can enter the server mixdown path.

## Architecture
Flutter Mixer → `/upload` → stored source → V44 mixdown job → FFmpeg filter graph → `amix` → output → download/save.

## Verification
- Node.js `--check` passed for the V44 audio server.
- Archive integrity verified after packaging.
- Flutter SDK is not installed in this environment, so Flutter analyze/build was not run.
