# CreatorOS V38 — Video Studio Production Standard

V38 is the production-hardening pass for the professional video editor.

## Added
- Export filename customization before download.
- Safe filename normalization.
- Project naming workflow.
- CreatorOS project JSON version 38 with forward-version guard.
- V38 autosave namespace.
- Render queue with one active FFmpeg job at a time to avoid GPU/CPU contention.
- Queued-job cancellation.
- Graceful render-service shutdown.
- Clear post-render state: ready to download.
- Existing save/open/autosave, frame stepping, trim/split, snap/ripple, multi-track audio/video/text/overlay, color, transform, transitions and export controls retained.

## Export flow
Edit -> Export -> Render -> Render Complete -> Name -> Download -> user chooses destination.

## Validation
Node render-service syntax is checked with `node --check`. Flutter compilation must be verified in a Flutter SDK environment; this build environment does not include Flutter CLI.
