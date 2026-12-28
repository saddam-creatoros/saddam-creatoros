# CreatorOS V30 — 2D + 3D Design Engine Standard

V30 adds a real 3D foundation alongside the professional 2D Design Studio.

## 3D foundation
- Scene object model with cube/sphere primitives.
- X/Y/Z position model.
- Rotation X/Y/Z and scale model.
- Perspective camera model.
- Material color and opacity.
- Depth-aware preview projection.
- Scene serialization model.
- Dedicated 3D Studio workspace and property panel.
- 2D Design Studio launches 3D Studio from the Design rail.

## Architecture
2D Scene Engine + 3D Scene Engine share the same project-oriented architecture so future versions can add GLB/GLTF/OBJ import, real GPU rendering, lighting, textures, animation and compositing without replacing the project model.

## Important scope
V30 is the 3D foundation/preview layer, not a production GPU 3D renderer yet. Real model import and physically based rendering are planned for later production milestones.
