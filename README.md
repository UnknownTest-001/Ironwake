# IRONWAKE

**A grounded coastal survival, sailing and mechanical-exploration game.**

Ironwake is set across a connected fictional maritime frontier during a late-industrial age. There is no magic system: the world's danger and possibility come from weather, geography, scarcity, human conflict, engineering and the sea.

The same world is being built in two playable presentations:
- **2D:** top-down coastal exploration with hand-authored sprite atlases.
- **3D:** third-person coastal exploration with a shared world-state and procedural blockout geometry.

Both modes use the same character records, spawn selection, inventory, permadeath rules and progression data.

## Current prototype

The first vertical slice includes:
- A title screen with 2D and 3D entry points.
- A random starting settlement for every new life.
- A persistent character save and an irreversible death archive.
- Basic movement, a hostile shore scavenger and close-range combat.
- Salvageable supplies, a workbench and a craftable hand-cranked winch.
- A docked skiff that can be boarded and moved.
- A first 8×8 coastal sprite atlas.

This is an early playable foundation, not the full multiplayer game. Sailing physics, a full modular machine editor, large-scale world streaming, authored animation sets and online persistence are planned systems rather than features already completed.

## Run it

1. Install **Godot 4.x**.
2. Import this repository's `project.godot`.
3. Press **F6/F5** or click Run Project.

No external services or Cloudflare account are required for the local prototype.

## Controls

| Input | Action |
|---|---|
| WASD / Arrow keys | Move |
| Space | Attack |
| E | Interact: salvage, craft or board/disembark |
| Escape | Return to title |

## Repository map

- `design/` — game, world, systems, language and art specifications.
- `scripts/` — shared character/save state, language database and 2D/3D prototype worlds.\n- `data/languages/` — machine-readable dictionaries and grammar definitions.
- `scenes/` — Godot entry scene.
- `assets/2d/` — sprite and writing atlases.
- `assets/3d/` — 3D asset standards and blockout notes.

## Design rule

The 2D and 3D versions are not separate games. They are two renderers for the same setting, rules, characters and world data. Any feature added to one mode should have a clear parity plan for the other.

## Status

Prototype milestone: **Coastal Outpost**. The game is being built in small, testable vertical slices. See [design/overview.md](design/overview.md) and [design/systems.md](design/systems.md).
