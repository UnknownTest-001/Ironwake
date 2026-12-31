# Core Ocean and Vessel Systems

## World simulation

The game is an open-water navigation and survival experience. A seeded world contains a continuous ocean region, procedurally positioned rocky islands and ten signal beacons. The same simulation state is consumed by the browser 3D renderer, browser 2D navigation view and native Windows builds.

The simulation is deterministic for a given world seed:
- Island centers, radii, peak heights and coast irregularity are generated from a seeded random stream.
- Beacon positions are tested against island clearances before being accepted.
- Water wave parameters are generated from the same seed.
- Character or vessel state advances using a fixed-step-friendly update with a clamped delta time.

## Vessel handling

The vessel is moved by throttle and heading:
- Forward and reverse input changes throttle.
- Throttle eases toward a target speed, rather than snapping instantly.
- Water and air resistance reduce velocity over time.
- Turning response scales with speed and throttle.
- The vessel's heading drives its movement direction.
- Mouse movement adjusts the 3D camera independently from the vessel heading.

The C simulation samples four points around the hull:
- Bow.
- Stern.
- Port side.
- Starboard side.

The difference between those wave heights drives vessel pitch and roll. The visible vessel mesh receives those same pitch and roll values so the 3D representation follows the physics state.

## Water

The water surface is a layered directional Gerstner model with eight wave components. Each layer has a direction, wavelength, amplitude, phase speed and steepness.

The CPU implementation supplies:
- Height evaluation.
- Surface displacement.
- Analytic normal approximation.
- Crest foam estimate.

The WGSL water pass uses the same wave family and augments it with micro-ripple noise, sky reflection, Fresnel weighting, depth absorption and foam shading.

## Islands and collision

The world contains 24 procedural island bodies. Their coast radius varies by angle and their height profile is shaped by a smooth falloff. Vessel-to-island contact applies a distance-based push-out, reduces speed and damages hull integrity.

The browser 3D shader also evaluates the same island data for the distant coastal silhouette. Instanced low-poly island geometry is rendered above the ocean with procedural material maps, image-based environment lighting and a directional shadow map.

## Signal beacons

Ten signal beacons are distributed over navigable water. Each has a world position, phase, active state and collected state.

A beacon is collected when the vessel enters its collection radius. Collection:
- Increments score.
- Updates the remaining beacon count.
- Changes the signal state in the shared C simulation.
- Removes the beacon from the subsequent 2D and 3D render state.

Beacons are navigation objectives, not combat rewards.

## Survival and hull integrity

Hull integrity is reduced by island collisions. It is exposed to both browser modes and native UI. Later survival systems should add water ingress, repair materials, exposure, fuel, stores, visibility and weather preparation.

Warnings must be understandable and tied to observable world conditions. Avoid hidden random damage and avoid forcing players to constantly manage meters when no meaningful decision is involved.

## 2D and 3D parity

The C simulation owns world state, vessel movement, islands, waves and beacon collection. Each presentation reads that shared state:
- 3D: WebGPU / WGSL, perspective camera, instanced island and beacon geometry, PBR material maps and shadow pass.
- 2D: C-generated 800×600 RGBA navigation framebuffer displayed through Canvas.
- Native Windows: SDL2 host with a wgpu-native 3D path and SDL2 texture-based 2D path.

A feature is not considered complete until it uses the shared state and both modes provide a useful presentation of it.
