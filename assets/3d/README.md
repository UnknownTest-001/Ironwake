# 3D Asset Pipeline

The current 3D coastal outpost is a procedural blockout created from Godot primitives. It proves scale, camera follow, environment lighting, a shoreline, dock, skiff, scavenger, workbench and a first machine placeholder.

Production 3D assets should be authored as reusable GLB modules with:
- 1 unit = 1 metre.
- Clean local origins and sensible pivots.
- Separate material slots for timber, iron, canvas, glass, stone and rope.
- Simple collision proxies that do not duplicate every visual detail.
- LODs for ships, buildings and large industrial structures.
- Shared item IDs that match the 2D data and localization keys.

Recommended folder layout:
- `characters/`
- `ships/`
- `architecture/`
- `machines/`
- `props/`
- `environment/`
- `materials/`

No 3D asset is considered production-ready until its 2D counterpart and interaction data are defined.
