# Development Roadmap

## Phase 1 — Coastal Outpost (current)

- Godot project and shared character state.
- 2D and 3D render paths.
- Randomized starting origin.
- Character-level permadeath and local archive.
- Basic movement, scavenger combat and salvage.
- Workbench and hand-cranked winch recipe.
- Boardable prototype skiff.
- First sprite atlas and art standards.

## Phase 2 — Reliable local gameplay

- Replace placeholder movement with character controllers and proper collision.
- Add combat states, stamina, attack recovery and weapon data.
- Build a functional inventory, equipment and journal interface.
- Add interaction prompts and contextual tooltips.
- Add shoreline collision, swimming and basic injury rules.
- Add 2D animation strips and 3D character rigs.
- Add automated scene and save smoke tests.

## Phase 3 — Sailing

- Add vessel data resources and several ship hulls.
- Implement wind, sail trim, rudder, current, draft and buoyancy approximations.
- Add anchor, docking, repair and cargo handling.
- Add chart, compass, sounding and weather UI.
- Create first connected island route.

## Phase 4 — Engineering

- Add component placement, snapping, connections and machine graphs.
- Implement shaft, belt, gear, pulley, crank and rope transmission.
- Add power, load, wear, fuel and repair systems.
- Add winch, pump, wind pump, saw bench and cargo lift.
- Persist machine assemblies and make both 2D/3D presentations read the same data.

## Phase 5 — Living coast

- Expand the six origin ports into a connected regional world.
- Add NPC schedules, trade, work orders, rumor networks and local reputation.
- Add salvage claims, wreck sites, caves, old industrial works and survey challenges.
- Add the language-learning and document-translation system.
- Add player expeditions and crew roles.

## Phase 6 — Shared world

- Server-authoritative character and permadeath records.
- Persistent ships, ports, player workshops and market state.
- Crew invitations, trading, claims and cooperative construction.
- Anti-cheat and disconnect-safe voyage persistence.
- 2D/3D mode compatibility tests for shared data.

## Release gate

Do not call a phase complete because its UI exists. It is complete only when the player can use the feature, its state saves, its edge cases are handled and the equivalent mode has been checked.
