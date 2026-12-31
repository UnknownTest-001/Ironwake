# Ironwake — Open-Water Game Overview

## High concept

Ironwake is a grounded open-ocean exploration and survival game. Players steer a small vessel through changing sea conditions, read the water, navigate around rocky islands and collect distant signal beacons. The world is generated from a deterministic seed so the same simulation can drive both 2D and 3D presentations.

The atmosphere is maritime and realistic in its physical cues: wind, wave scale, water color, distance, visibility, hull response and the need to choose a route.

## Player experience

The player should feel responsible for a vessel in a large environment. The sea is the main space; islands are landmarks, hazards and shelter opportunities. A beacon on the horizon creates a readable objective, while the weather and islands determine how difficult the route will be.

## Core loop

1. Set out from open water.
2. Read the sea state and keep a heading toward a visible signal.
3. Adjust throttle and steering to avoid rocky island coasts.
4. Manage the vessel's momentum and preserve hull integrity.
5. Collect signal beacons and watch the navigation display update.
6. Continue to the next signal while sea conditions change.

## Two presentations, one simulation

- **3D mode:** a perspective voyage view with Gerstner waves, sky lighting, procedural coastline, a visible vessel, instanced islands, emissive signals, PBR maps and directional shadows.
- **2D mode:** a top-down chart/radar presentation showing the vessel heading, waves, island outlines, signal beacons, hull and score.

Both are powered by the same C simulation. The browser build uses WebAssembly; native Windows builds use SDL2 and wgpu-native for 3D or SDL2's texture presentation for 2D.

## Realism and readability

The game is not a strict maritime simulator. Controls are responsive and the physics are simplified, but movement, buoyancy, collision, weather and navigation should behave consistently. Realistic materials and lighting must support readability rather than obscure hazards.
