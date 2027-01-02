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


## 2027 Second-Pass Gap Sweep — additional features not to omit

A second official-source sweep found additional capability areas that must be covered by the CreatorOS product plan, beyond the first audit. These are additions, not replacements.

### P0 — Core creator workflow gaps
- AI AutoCut / highlight extraction that can turn long footage into multiple ready-to-edit clips.
- Script-to-video workflow: idea → script → scenes → voiceover → music → editable timeline.
- Text-to-video, image-to-video and AI music generation where providers/legal rights permit.
- AI avatar/talking-photo/character workflows, including lip-sync and consent controls.
- AI eye-contact correction and speech/voice enhancement.
- AI content search across the user's own media using natural-language queries.
- Automatic scene/shot classification and best-take selection.
- Multicam live/source view and faster sync workflows.
- Dual/source viewer and fast-review workflow for professional editing.
- Source/record monitors and reusable edit presets.
- Camera-original/RAW-aware media pipeline where supported.
- Proxy generation, background caching and optimized playback for weak devices.

### P0 — Color, VFX and motion completeness
- Primary color controls: temperature, tint, exposure, contrast, pivot/midtone detail and saturation.
- Color wheels, qualifiers and tracked masks.
- HDR/wide-gamut color pipeline where platform/export supports it.
- Node-based compositing/VFX graph for advanced desktop workflows.
- 2D/3D camera tracking, planar tracking and point tracking.
- Rotoscopy, keying, compositing and particle/effects architecture.
- Advanced animation curve editor.
- Motion-graphics/effects browser with searchable presets.
- Reusable effect/transition/title presets.
- Lens/camera effects and motion-blur controls.
- Depth-aware effects where supported.

### P0 — Audio/capture completeness
- ADR/voice replacement workflow.
- Foley/SFX workflow and searchable sound library.
- De-esser and hum removal.
- Voice isolation plus music/dialogue separation.
- Sample-accurate editing.
- Multichannel delivery: stereo, 5.1, 7.1 and immersive/spatial audio where platform supports it.
- Audio waveform/peak cache for fast navigation.
- Input/output device routing and monitoring.
- Live recording monitoring with latency-safe controls.
- Remote recording quality checks and separate isolated tracks.
- Automatic audio/video sync from camera and external recorder sources.

### P0 — Photo/design completeness
- RAW photo import and non-destructive RAW adjustments where supported.
- Tethered/live camera capture where platform/device APIs permit.
- Photo albums/collections and metadata.
- Smart crop/reframe with subject awareness.
- Perspective correction and lens correction.
- Content-aware/object-aware erase and replacement.
- Advanced selection refinement: hair/edges/foreground/background.
- Color profiles and print/export color-management workflow.
- Multi-page documents and reusable component styles.
- Component/variant system for repeated design elements.
- Design version compare and visual diff.

### P1 — AI product moat
- AI Creative Director: understands the whole project and can recommend/edit multiple steps.
- AI project brief → storyboard → shot list → production checklist.
- AI hook/title/thumbnail/description/hashtag generation with editable outputs.
- AI clip repurposing into platform-specific variants.
- AI dubbing with speaker preservation and consent controls.
- AI subtitle styling and speaker-aware caption design.
- AI-generated B-roll suggestions tied to timeline gaps.
- AI music matching to scene mood/tempo.
- AI beat-sync editing.
- AI quality diagnosis that explains why footage/audio is poor before enhancement.
- AI batch processing across many clips/assets.
- AI job priority, quota and cost visibility.
- AI provenance/consent/license metadata for generated assets.

### P1 — Asset, project and cloud workflow
- Global asset browser shared across all studios.
- Collections, smart folders, favorites, tags and saved searches.
- Asset deduplication and "where used" references.
- Font management and missing-font detection/replacement.
- Media relink with search-by-filename/path/metadata.
- Project archive/package export for portability.
- Project duplicate/fork/branch.
- Cross-device project sync.
- Selective offline project availability.
- Storage quota dashboard and cleanup recommendations.
- Background upload/download queue with retry.
- Large-file resumable transfer.
- Import from supported cloud providers where connectors/APIs permit.

### P1 — Collaboration/review
- Shareable web review player.
- Timecode comments and threaded discussions.
- Approval states: Draft → Review → Changes requested → Approved.
- Viewer-specific permissions and expiring share links.
- Version compare with side-by-side/before-after preview.
- Presence, cursors/playhead and selection indicators.
- Review annotations/drawing on video/design frames.
- Change history/audit trail.
- Restore previous project version without destroying current work.
- Client-friendly presentation/review mode.

### P1 — Publishing and creator growth
- Platform-specific export presets and validation.
- Auto aspect-ratio/length/caption adaptation per platform.
- Thumbnail generator with multiple variants.
- Title/description/hashtag/keyword generator.
- Chapter generation from transcript.
- Caption file export: SRT/VTT and burned-in captions.
- Publish queue with retry and status history.
- Direct publishing connectors where official APIs permit.
- Content calendar.
- Scheduled publishing where platform APIs permit.
- Campaign/project grouping.
- UTM/link metadata support where relevant.
- Basic post-publish performance import where official APIs permit.
- Reuse an existing project as a new platform variant without changing the master.

### P1 — Professional usability and accessibility
- Fully customizable keyboard shortcuts.
- Command palette/search-all-actions.
- Contextual inspector and properties panel.
- Dockable/resizable desktop panels.
- Fullscreen/focus editing mode.
- Touch and gesture editing on mobile/tablet.
- Stylus/pressure support where device APIs permit.
- High-contrast/accessibility modes.
- Keyboard-only navigation.
- Screen-reader labels for controls.
- Localization/internationalization architecture.
- Autosave indicator and explicit recovery state.
- Error center showing failed uploads/renders/AI jobs with retry.
- Global notifications/activity center.

### P2 — Advanced / future-facing
- Spatial/immersive video workflows.
- 360°/VR media support.
- Stereoscopic media support where technically justified.
- Advanced 3D scene tools, camera rigs and lighting.
- 3D asset import/export and material workflows.
- Plugin/extension boundary for future third-party effects/audio tools.
- API/automation layer for power users and teams.
- Batch project rendering/export.
- Render farm/parallel processing architecture for scale.
- Enterprise admin, audit and policy controls.

### Second-pass release rule
Before public release, each item above must be classified as:
**Implemented / Partial / Missing / Platform-limited / Planned**.

A feature may only be marked Implemented after a real user action is connected to its underlying engine, persisted project state, preview and final output. Decorative buttons do not count.
