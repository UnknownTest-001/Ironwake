# Core Systems

## Permadeath and character continuity

Ironwake uses character-level permadeath.

- A character has one life. When health reaches zero, the character record is marked dead and moved into the permanent voyage archive.
- A dead record cannot be restored, revived or loaded as an active character.
- The player may begin a new life after the archive screen. That survivor receives a new random origin and a new starter kit.
- The world and discovered geography should persist independently of the individual character wherever the game mode supports persistent worlds.
- A death record stores the character ID, origin, cause, time, inventory snapshot and notable achievements.
- The interface must communicate risk before the player commits to dangerous activities. Permadeath should be severe but understandable, not hidden behind ambiguous UI.

The local prototype stores one active life and an archive in a JSON save. It does not yet implement server-authoritative multiplayer or anti-cheat protection.

## Combat

Combat is deliberate and grounded. Readability matters more than flashy effects.

- Weapons have reach, weight, recovery, stamina cost and handling characteristics.
- Attacks have commitment; blocking, dodging, spacing and terrain matter.
- Armor is equipment with weight and coverage trade-offs, not a numerical fantasy tier.
- Injuries can affect movement or handling in later milestones, but should never create an untelegraphed instant failure.
- Hostile encounters include clear escape opportunities. The goal is tense decision-making, not unavoidable damage.

Prototype combat currently uses a simple close-range attack and a single dockside scavenger. It is a systems placeholder.

## Sailing and navigation

Ships are working vehicles rather than cosmetic fast travel.

A ship is assembled from:
- Hull and internal structure.
- Mast, rigging and sail plan.
- Rudder and steering.
- Anchors, mooring lines and deck fittings.
- Storage, repair supplies and navigation instruments.
- Optional powered equipment for later ship classes.

Future sailing simulation should model wind direction, sail trim, current, hull damage, draft, cargo mass, visibility and crew labor. The first prototype only proves boarding and basic movement.

## Engineering and machines

Machines are physical assemblies with readable inputs and outputs. A machine should be understandable by following its power path.

**Power source → transmission → work head → control and safety.**

Power sources include human effort, wind, flowing water and steam. Transmission includes shafts, belts, chains, gears, pulleys and rope. Work heads include pumps, winches, saws, presses, lifts and workshop tools.

Each machine has:
- A bill of materials.
- A footprint and placement requirement.
- Power input and output.
- Speed, torque or throughput.
- Wear, maintenance and failure conditions.
- A clear use case in the world.

First recipe: **hand-cranked winch**. Prototype cost: 2 timber + 2 scrap. It demonstrates the material and recipe loop. Later versions should require a crank, axle, bearings, drum, ratchet, rope and anchor frame as separate components.

## Resources and crafting

Initial resource categories:
- Timber: planks, beams, poles and salvage wood.
- Scrap: reusable iron, fasteners and damaged fittings.
- Rope: line, cable and rigging.
- Cloth: sailcloth, canvas, bandages and covers.
- Food and fresh water: expedition supplies.
- Fuel: charcoal and coal for powered equipment.
- Stone and lime: foundations, repairs and construction.

Crafting should not turn arbitrary ingredients into unexplained outputs. Recipes represent plausible assembly processes and can be learned from plans, workers, manuals and observation.

## Survival

Survival pressure comes from exposure, fatigue, food, water, injuries, weather and equipment condition. These systems should create preparation decisions, not constant meter babysitting. The prototype currently includes health only; other survival needs are planned.

## Progression

Progression is practical knowledge rather than supernatural ability trees:
- Tool handling and weapon practice.
- Navigation and chart reading.
- Ship handling and repair.
- Materials knowledge and salvage appraisal.
- Mechanical design and machine operation.
- Regional knowledge and languages.
- Negotiation, trade and reputation.

The player improves through practice, teachers, plans, field notes and successful expeditions.

## Multiplayer direction

Future shared-world play should support crews, shared ship ownership, trade, salvage claims, cooperative construction and contested routes. The first milestone is intentionally single-player so the character, world and machine systems can be proven before networking is added.
