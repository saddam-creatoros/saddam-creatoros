# CreatorOS V20 — Design Studio Professional

V20 turns the Design Studio into a more complete canvas product.

## New in V20
- Real PNG export from the canvas using Flutter's `RenderRepaintBoundary`.
- Canvas background controls.
- Project JSON now stores canvas size and background.
- Canvas presets: 16:9, 1:1, 9:16 and 4:5.
- Existing V19 features retained: asset library, editable typography, transforms, rotation/resize handles, layers, alignment/distribution, gradients, borders, shadows, clipping, blend modes, undo/redo and project save/load.

## Product direction
Design Studio remains canvas-first and cross-platform. Export is performed from the rendered Flutter canvas; final production export can later be connected to a dedicated rendering service for SVG/PDF/video-backed designs.

## Validation note
The archive was checked for structure and source integrity. Flutter CLI is not installed in the build environment, so a local `flutter analyze`/`flutter build` could not be executed here.
