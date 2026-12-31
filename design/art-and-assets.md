# Visual Direction and Asset Pipeline

## Visual identity

Ironwake should feel like a lived-in maritime world in a late-industrial age: salt-stained timber, oxidized iron, patched canvas, tar, rope, chalk, coal soot, wet stone, glass lenses and worn leather.

The style is **stylized realism** rather than high fantasy. It can be painterly and atmospheric, but machines, tools, architecture and clothing should look buildable and historically plausible.

Visual reference principles:
- Use deliberate silhouettes and weighty animation for combat.
- Use large environmental landmarks, layered ruins and environmental storytelling.
- Make sea, weather, islands and ships visually readable.
- Make machines legible as connected systems with visible shafts, belts, pulleys and moving parts.
- Do not copy recognizable characters, maps, logos, UI layouts or assets from reference games.

## Palette

| Use | Color |
|---|---|
| Deep water | #284B55 |
| Shallow water | #54777A |
| Weathered timber | #80664B |
| Salt-worn wood | #B08B61 |
| Iron | #737975 |
| Oxidized iron | #63736E |
| Canvas | #D5CBB4 |
| Coastal grass | #73765C |
| Soot / ink | #1B292E |
| Warning rust | #A45D49 |

## 2D asset standards

- Tile and character target: 24×24 logical pixels for the first prototype.
- Sprite sheet layout: 8 columns × 8 rows.
- Atlas size: 192×192 pixels, with 24×24 cells.
- Keep silhouettes readable at 1× and 2× display scale.
- Character animation should use consistent foot position and body pivot.
- Do not bake shadows into every sprite; use separate shadow or lighting layers where needed.
- Keep terrain tiles seamless at edges.
- UI icons should be separate from world sprites and use consistent stroke weight.

The first art atlas is `assets/2d/sprites/coastal_atlas.png`. A manifest describes its rows. Current gameplay uses one character cell as a placeholder; later work should split the sheet into named atlases and add directional animation frames.

## Sprite sheet families to build

1. **Characters:** idle, walk, run, attack, block, stagger, climb, swim, carry, interact; four or eight directions.
2. **Tools:** hatchet, hammer, pry bar, wrench, chisel, lantern, compass, chart, spyglass, fishing gear.
3. **Weapons:** utility knife, cutlass, boarding axe, short spear, club, service sabre; no oversized fantasy weapons.
4. **Ships:** hull sections, rudder, mast, sail states, anchor, rope coils, deck fittings and repair patches.
5. **Machines:** crank, shaft, bearing, gear, belt, pulley, winch, pump, saw, press, boiler and gauge.
6. **Environment:** water edges, sand, gravel, grass, reeds, cliffs, rock, timber deck, brick, stone and mud.
7. **Props:** crates, barrels, cargo bundles, tools, benches, sheds, lamps, docks, signal posts and wreckage.
8. **Effects:** spray, wake, rain, smoke, dust, sparks, impact, steam vent and lantern glow.

## 3D standards

- World scale: 1 Godot unit = 1 metre.
- Characters: approximate human height 1.7–1.9 m.
- Modular architecture: 0.25 m and 0.5 m increments.
- Use physically based materials with realistic roughness variation.
- Separate wood, iron, cloth, glass, stone and rope materials.
- Prefer modular GLB assets with clean origins and collision proxies.
- Keep texture sizes practical: 512–2K for props, 2K–4K for hero ship and large structures when justified.
- Include LODs and collision meshes for large environments.

## Naming convention

Use lowercase snake_case and stable IDs:
- `chr_dockhand_idle_south`
- `itm_hatchet_iron`
- `veh_skiff_hull_a`
- `mach_hand_winch_01`
- `tile_sand_wet_edge_ne`
- `loc_greyhaven_breakwater`

Never use display names as asset IDs; display names may be localized.

## 2D / 3D parity

Every gameplay object should have a shared data definition and two presentations:
- Shared ID, dimensions, weight, durability, recipe and interaction behavior.
- 2D sprite or animation set.
- 3D model, materials, collision and LOD setup.
- Same inventory icon, localization key and audio event.

This prevents the two versions from drifting into separate games.
