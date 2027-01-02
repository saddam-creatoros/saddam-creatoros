# CreatorOS Competitor Gap Audit — 2027

This supplements V1–V64. No agreed feature is removed.

## Benchmarks
CapCut: keyframes, masks, blend modes, HSL/curves, speed curves, effects/transitions, filters, stock media, music/SFX, stickers, captions, background removal, AI improvement and creator workflows. citeturn517438search5turn517438search13

Premiere Pro: ripple/roll/slip/slide editing, multicam, text-based editing/transcription, semantic media search, AI object masking/tracking, generative extend, speech enhancement, captions/translation and responsive graphics. citeturn487145search1turn487145search11turn487145search13

DaVinci Resolve: dedicated Edit/Cut/Fusion/Color/Fairlight/Media/Deliver workspaces, multicam, advanced color, node-based VFX/motion graphics, tracking/rotoscoping/keying and professional audio. citeturn517438search2turn487145search7

Photoshop: nondestructive layers/masks, object removal, clone/heal, brushes, artboards, advanced color and generative fill/expand/relight/harmonize. citeturn487145search0turn487145search2turn487145search5

Audition: multitrack/waveform, spectral editing, noise reduction, remix and autoducking. citeturn517438search3turn517438search12

Descript: transcript editing, automatic transcription/speaker labels, filler/retake removal, remote recording, screen recording, AI co-editor, eye contact, studio sound, background workflows, clips, translation/dubbing, publishing, chapters/show notes and collaboration/version history. citeturn517438search0turn517438search1

## P0 — Release-critical additions

### Editor foundation
- Global transactional undo/redo across Video, Audio, Design, 3D and project settings.
- Redo after undo; new edit clears redo stack.
- Copy/paste, duplicate, multi-select, delete.
- Keyboard shortcuts + command palette.
- Autosave, crash recovery, named snapshots, restore.
- Non-destructive edits and before/after comparison.
- Missing-media detection and relink.
- Render/export preflight, validation, retry and safe cancellation.
- No dead buttons: every visible control must work or clearly show unavailable state.
- Same project state must drive preview and final render.

### Video
- Slip, roll and slide edits.
- Lift/extract and overwrite.
- Multicam sync/viewer.
- Proxy/optimized media.
- Media bins/folders/tags/metadata.
- Semantic media search.
- Adjustment clips, nested/compound clips.
- Motion/object tracking.
- AI subject/object masking, rotoscoping, feather/invert.
- Chroma key/green screen.
- HSL, curves, color wheels, LUT support.
- Stabilization controls.
- Optical-flow interpolation, speed curves, freeze frame, reverse, motion blur.
- Blend modes.
- Title/motion-graphics templates.
- Auto captions, speaker detection, transcript editor.
- Filler/pause removal.
- Translation and dubbing.
- Scene/shot detection and beat markers.
- Auto reframe for 16:9/9:16/1:1/4:5.
- Stock media/music/SFX/sticker library architecture.
- Social export/publish profiles, thumbnails, chapters and metadata controls.

### Audio
- Spectral frequency editor with selection/brush/lasso.
- De-click, de-hum, de-reverb.
- Voice isolation and speech enhancement.
- Breath/plosive reduction.
- Automatic silence/pause/filler removal.
- Music remix/length adaptation.
- Beat detection, pitch correction and quality time-stretch.
- Phase/polarity; mono/stereo/dual-mono conversion.
- Stem separation where supported.
- Loudness matching.
- LUFS integrated/short-term/momentary, true peak, RMS, LRA.
- Broadcast/podcast/music delivery presets.
- Sidechain ducking, buses, sends/returns and automation.
- Non-destructive effects rack with bypass and A/B.

### Design/photo
- Multiple artboards/pages.
- Pen/path tool and editable vector nodes.
- Boolean shape operations.
- Brush/eraser/smudge.
- Clone/healing tools.
- Object/background removal.
- Smart selections.
- Non-destructive adjustment layers.
- Masks with feather/density.
- Curves/levels/HSL/color balance.
- Camera-RAW-style adjustments.
- Before/after compare.
- Generative fill/expand/remove.
- Relight and Harmonize.
- AI reference image workflow.
- Layer cleanup/rename.
- Print-ready PDF with bleed/crop marks/DPI.
- SVG/PNG/JPEG/WebP/TIFF where practical.

### AI Creative Hub
- Natural-language AI co-editor that creates editable changes.
- Auto transcription + speaker labels.
- Transcript-first editing.
- Filler/retake removal.
- Highlight/clip extraction.
- Auto social reframing.
- Scene/shot understanding.
- Object/background removal and tracking.
- Voice cleanup.
- Text-to-speech and rights/consent controls.
- Translation/dubbing.
- AI image generation.
- AI video/sound generation where available and legally supportable.
- Prompt history.
- AI job progress/cancel/retry.
- Every AI action reversible.

### Capture
- Camera recording.
- Screen recording.
- Microphone/system audio where OS permits.
- Remote guest recording with separate tracks.
- Teleprompter.
- Countdown, pause/resume and recovery.
- Device selection and live monitoring.

## P1 — Product advantage
- Unified asset library with folders, tags, favorites, search, duplicate detection and usage locations.
- Stock provider abstraction for media/music/SFX/templates.
- Brand assets, fonts and license metadata.
- Shareable review links.
- Timecoded comments, threads, approvals and version compare/restore.
- Activity/audit log.
- Offline queue and reconnect.
- Publishing presets for TikTok, YouTube, Instagram, Facebook, X, LinkedIn and podcast.
- Automatic aspect-ratio adaptation and safe-zone validation.
- Caption burn-in/sidecar export.
- Generated thumbnail/title/description/hashtags.
- Direct publishing connectors where APIs permit.
- Command palette, contextual inspector, dockable desktop panels, mobile gestures, shortcut customization, fullscreen/focus mode, accessibility and localization.

## Undo/Redo contract
1. Every mutation is a reversible command.
2. Related changes from one user action form one transaction.
3. Undo moves the transaction to redo.
4. New mutation after undo clears redo.
5. Autosave persists recoverable history.
6. Failed operations never enter history.
7. Save/export does not clear edit history.
8. AI action is one reversible transaction.
9. Snapshot restore is itself undoable.
10. Remote collaborative changes remain conflict-aware and separate from local history.

## Release gate
CreatorOS is not release-ready until every visible button has a real action or explicit unavailable state; each studio can import, edit, save, undo, redo, recover and export; preview and final render use the same project state; errors are recoverable; and mobile/desktop flows pass smoke tests.

Do not copy competitor branding/UI. Take the best workflows and make CreatorOS simpler, faster and affordable.
