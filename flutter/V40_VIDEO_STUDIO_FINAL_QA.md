# CreatorOS V40 — Video Studio Final QA & Performance

V40 is a production-hardening pass over V39.

## Added
- Local project validation before export.
- Server-side `/preflight` validation before render.
- Render queue limit to protect CPU/GPU resources.
- Queue position exposed through job status.
- Upload file-size guard (2 GB).
- Render output metadata stripping for deterministic exports.
- FFmpeg thread auto-selection.
- Project schema 40 and V40 autosave key.
- Export is blocked early when clips, trims, speed, FPS, resolution or quality are invalid.

## Export flow
`Edit → Validate → Preflight → Queue → Render → Progress → Complete → Download/Save`

## QA note
Node render-service syntax is checked with `node --check`. Flutter compilation still requires a machine with the Flutter SDK installed; this environment does not provide the Flutter CLI.
