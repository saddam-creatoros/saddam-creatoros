# CREATOROS_CONTINUE_V66_STEP_67

Date: 2027-01-02
Baseline: CreatorOS V66/V67 worktree on `main`
Latest observed HEAD before this audit: `c8a9122587e1245673f3fff2a7d24308a14d26a84`

## Purpose

Deep-audit Video Studio before adding new editor features. This step intentionally prioritizes integration correctness over adding more UI.

## Code audit findings

### P0 — production integration mismatch

1. `flutter/lib/services/render_api.dart` still targets the legacy `/upload`, `/preflight`, `/render`, and `/jobs/:id` contract.
2. Current `render-service/production-server.mjs` exposes authenticated production processing at:
   - `POST /storage/presign`
   - `POST /storage/assets/:id/complete`
   - `POST /jobs/video/render`
   - `POST /jobs/ai/enhance`
   - `GET /jobs/:id`
   - `DELETE /jobs/:id`
3. Production video rendering currently accepts an `assetId` plus enhancement settings. It does NOT yet accept the complete CreatorOS timeline/project JSON. Therefore simply changing the Flutter client endpoint would be unsafe: split/trim/multi-clip/transitions/keyframes could be ignored by the backend.
4. Production routes require Bearer authentication. Video Studio's current `RenderApi` has no authentication-token integration.
5. The production job response supplies a signed `downloadUrl`; the current Video Studio expects an `output` path and constructs a URL differently.

### P0 — media/timeline correctness

- Video import reads the file into memory before upload. This is expensive on mobile and can cause memory pressure for large files.
- Audio import hardcodes source duration to 10 minutes instead of reading actual media duration. This can produce incorrect timeline behavior and export validation.
- Preview uses one `VideoPlayerController`, so it previews the imported source rather than a composed multi-track timeline. Final-render parity is therefore not established.
- Timeline drag/move/trim updates editor state locally, but the preview controller is not composed from the edited timeline.
- Caption insertion creates a fixed five-second caption with literal `Your caption`; there is no verified caption editing/render pipeline in the current production path.
- Keyframe toggles persist keyframe values in the editor model, but no verified compositor/render path was found that applies those keyframes to final output.
- Transition and blend-mode state exists in the editor model, but current production video jobs do not consume the full project state.
- Autosave currently catches all errors silently and clears `dirty` after any successful autosave call. Recovery of media/controller state is not verified.
- Autosave stores project JSON locally, while uploaded media references are remote. Missing-media/relink behavior is not implemented.

### P1 — timeline UX/performance

- Timeline width is capped between 2,500 and 12,000 px and the ruler paints up to 120 seconds. Longer projects need a scalable viewport/virtualization strategy.
- Timeline renders every clip widget in each track on every rebuild; large projects can become expensive.
- There is no audio waveform cache/visual waveform in the current timeline.
- Mobile layout is not truly mobile-first: the main editor uses a fixed 86 px rail, 300 px inspector, a large timeline and desktop-oriented app bar.
- There is no verified touch gesture model for clip trimming/moving/zooming on narrow screens.
- Dragging the playhead updates editor state continuously; no throttling/debouncing strategy is visible for very large projects.
- `seekFrame` derives frame duration from the selected FPS, but the preview source frame rate is not verified against the project FPS.

## Competitor/user research

- CapCut users have repeatedly complained that effect/transition search can disappear or be unavailable, making large libraries painful to navigate. A January 2026 Reddit thread explicitly describes users losing hours scrolling through thousands of effects. citeturn217629reddit46turn217629reddit48
- Premiere users report timeline/scrubbing lag and delayed edits even on powerful machines; this reinforces that CreatorOS should treat timeline responsiveness as a product feature, not only a rendering concern. citeturn217629reddit47turn217629reddit51turn217629reddit56
- CapCut's current desktop workflow includes multitrack editing, keyframes, captions, audio cleanup, AI tools and social-oriented export. citeturn150716search4turn150716search16
- DaVinci emphasizes fast timeline editing, context-sensitive trimming, searchable/organized effects and transitions, audio waveform visibility, and advanced trim operations such as ripple, slip and slide. citeturn150716search1turn150716search8turn150716search11
- Canva's current video editor emphasizes a multi-track timeline, visual audio waveforms, precise trimming/zoom, editable timeline captions and mobile-friendly creation. citeturn150716search0turn150716search5turn150716search15

## User pain → competitor gap → CreatorOS gap → implementation

### A. "I can find the tool, but the edit doesn't reliably survive export."
**Competitor gap:** Powerful editors still expose complex pipelines where preview/render problems and timeline performance are common user complaints.

**CreatorOS gap:** The current editor has a mature-looking timeline model, but production rendering does not consume that complete model.

**Complete implementation:** Build one canonical `VideoProject` payload consumed by both preview/compositor and server FFmpeg render. It must include tracks, clip source IDs, trim ranges, start times, speed, volume/mute, transforms, opacity, rotation, blend mode, transitions, captions and keyframes. Add server-side validation and deterministic render tests.

### B. "I can search tools, but I still don't know what CreatorOS actually supports."
**Competitor gap:** Large libraries become discoverability problems.

**CreatorOS gap:** Search exists, but search results must be capability-aware and must not expose actions whose engine is not wired.

**Complete implementation:** Search should return only actions whose status is Implemented or Platform-limited. Each result should show category + short description + supported platforms. Unsupported actions should be clearly labeled "Coming soon" rather than executable.

### C. "Timeline gets slow as the project grows."
**Competitor gap:** Premiere/CapCut users report timeline lag; DaVinci explicitly optimizes trimming and fast workflows.

**CreatorOS gap:** Timeline currently paints all clips and has no virtualization/waveform cache.

**Complete implementation:** Introduce timeline viewport virtualization, cached waveform thumbnails, batched editor notifications during drag, and a lightweight timeline render model separate from full project state.

### D. "Mobile editing feels like a desktop UI squeezed onto a phone."
**Competitor gap:** Canva explicitly provides mobile timeline workflows and mobile creation flows.

**CreatorOS gap:** Fixed rail/inspector dimensions and desktop-first controls.

**Complete implementation:** Responsive editor shell:
- phone: bottom tool sheet + collapsible inspector + compact timeline
- tablet: split inspector
- desktop: rail + inspector
- touch: pinch timeline zoom, drag clip, edge trim handles, long-press context actions

### E. "Audio and captions look present but are not production-complete."
**Competitor gap:** Canva/CapCut provide caption workflows and visible audio editing aids; DaVinci provides waveform-based editing.

**CreatorOS gap:** audio duration is hardcoded and caption creation is fixed-text/fixed-duration.

**Complete implementation:** Read actual audio metadata/duration, add waveform cache, editable caption segments, and include both in the canonical render payload.

## Release gate from this audit

Video Studio must not be called production-complete until:

1. Authenticated upload uses production storage.
2. Multi-clip project state is persisted server-side.
3. Preview uses the same canonical project state as render.
4. Server render consumes the same canonical project state.
5. Split/trim/move/speed/volume/transform/caption/transition/keyframe changes survive export.
6. Render progress, cancellation, retry and signed download work against the production API.
7. Missing media is detected and recoverable.
8. Mobile and desktop smoke tests pass.
9. Large timeline smoke test passes without pathological rebuild behavior.
10. No visible action is executable unless its underlying engine is wired.

## Next implementation order

**STEP 68 — Production Video Pipeline Unification**

Do not add another cosmetic editor feature first.

Implement:
1. authenticated production API adapter;
2. resumable/stream-safe asset upload path;
3. canonical video project schema/version;
4. project save/load integration with production project CRUD;
5. server-side timeline render job accepting canonical project JSON;
6. signed output URL handling;
7. render retry/cancel/error states;
8. deterministic render smoke test with a tiny fixture project;
9. only then re-audit transitions/keyframes/captions/quality enhancement end-to-end.

