# Development Roadmap

## Phase 1 — C/WASM foundation (current)

- C11 vector/matrix math and shared engine API.
- Deterministic seed-based world generation.
- Eight Gerstner water components.
- Vessel throttle, steering, drag and four-point buoyancy response.
- Island collision and hull integrity.
- Ten signal beacons and collection state.
- C-generated albedo, normal, ORM, height and HDR environment maps.
- C 2D RGBA framebuffer.
- WebGPU 3D browser view with instanced islands/beacons and directional PCF shadows.
- Docker/Nginx Railway deployment and Windows build/installer scripts.

## Phase 2 — Complete 3D render graph

- Move the browser and native 3D backends onto the same pass structure.
- Render HDR scene color and linear depth.
- Add a normal target for SSAO.
- Assemble SSAO and bilateral filtering.
- Assemble bright-pass extraction and multi-level Dual-Kawase bloom.
- Assemble depth-of-field and final ACES tone mapping.
- Add proper mip chains for the environment and material textures.
- Add GPU frustum culling and LOD for distant islands.

## Phase 3 — Better navigation and survival

- Add compass bearing, speed units and distance-to-beacon.
- Add tide/current model and local wind direction.
- Add changing weather fronts and visibility.
- Add hull leak simulation, repair actions and repair materials.
- Add fuel and stores for longer voyages.
- Add chart markers and a simple navigation log.

## Phase 4 — Vessel and world content

- Add multiple hull profiles with different mass, draft and handling.
- Add mooring, anchoring, docking and beaching.
- Add authored island silhouettes, cliffs, reefs and safe passages.
- Add seabirds, drifting debris and other non-combat environmental encounters.
- Add a workshop and practical shipboard machines as optional expansion systems.

## Phase 5 — Cross-platform release

- Validate native builds on Windows x64 with SDL2 and wgpu-native.
- Produce and test the Inno Setup installer.
- Add controller support and accessibility settings.
- Add performance presets and dynamic resolution.
- Test both 2D and 3D modes on supported browsers and Windows hardware.

## Release gate

A phase is complete only when its systems compile, are playable, save their relevant state, and have automated or repeatable validation. A file existing in the repository is not the same as a feature being fully integrated.
