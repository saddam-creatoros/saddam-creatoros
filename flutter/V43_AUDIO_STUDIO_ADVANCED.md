# CreatorOS V43 — Professional Audio Studio Advanced

- Real FFmpeg EQ, compressor, reverb, limiter and noise-gate controls.
- Existing trim, split, fade, pan, volume and speed remain render-backed.
- 0.25x–4x speed uses chained `atempo` filters.
- Effect parameters persist in V43 project JSON.
- WAV / MP3 / M4A export with user-selected save destination.
- Render queue and cancellation retained.

Flutter compilation was not claimed because Flutter SDK is unavailable in this environment. Node audio service is syntax-checked with `node --check`.
