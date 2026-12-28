# CreatorOS V13 Architecture

V13 focuses on the compositor layer. The project model now carries transform, opacity, color-grade, rotation, blend-mode and keyframe state so the same source of truth can drive preview and final render.

### Pipeline
Media -> Timeline -> Compositor State -> Preview -> Render Graph -> FFmpeg -> MP4

### Next
V14 should implement actual animated interpolation between keyframes, GPU preview, masks, chroma key, LUT/color presets, transition packs, waveform/waveform caching, and render-cache reuse.
