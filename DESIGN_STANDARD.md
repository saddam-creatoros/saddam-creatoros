# CreatorOS V15 — Design Studio Standard

V15 upgrades Design Studio toward a professional canvas workflow.

## UX standard
- Canvas-first workspace
- Dedicated create rail: Text, Assets, Elements, Effects
- Design rail: Layers, Templates, Brand Kit
- Inspector-first editing with Position, Size, Rotation, Opacity and Appearance
- Explicit Preview and Export actions
- Zoom, Snap and Grid controls
- 8px spacing/grid language
- High-contrast dark workspace with white artboard

## Architecture targets
- Layer model should remain serializable into project JSON.
- Future assets should use stable IDs rather than widget-local state.
- Future vector shapes should be SVG/path based where possible.
- Export targets: PNG, JPG, WebP, SVG and PDF.
- Next interaction layer: drag handles, multi-select, guides, snapping and keyboard shortcuts.
