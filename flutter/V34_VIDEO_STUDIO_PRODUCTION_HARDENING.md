# CreatorOS V34 — Video Studio Production Hardening

V34 builds on V33 and focuses on reliability before Audio Studio integration.

## Added
- Cross-platform media controller abstraction: native file playback + Web Blob playback path.
- Web-capable upload path using FilePicker bytes when a native path is unavailable.
- Project Save + Open using JSON bytes.
- Autosave/recovery using SharedPreferences.
- Export progress bar driven by render duration.
- Render cancellation with server-side process termination.
- Track visibility and lock controls in the timeline.
- Export configuration remains part of the project file.
- Render API supports byte uploads and cancellation.

## Production direction
- Video Studio remains the source of truth for the timeline and project schema.
- Heavy rendering stays outside the Flutter UI in the render service.
- GPU AI processing remains a separate worker tier; V34 does not fake GPU processing.
- Web media uses browser object URLs for preview; cloud rendering remains the heavy-processing path.

## Verification
The archive structure and server-side JavaScript were checked in this environment. Flutter SDK was not available here, so a Flutter build/analyze run is not claimed.
