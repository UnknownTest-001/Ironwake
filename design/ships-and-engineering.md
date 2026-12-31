# Ships, Navigation and Coastal Engineering

## Vessel classes

Ship classes are defined by working role, not by fantasy rarity. Every class has a load, draft, crew requirement, handling profile, repair profile and upgrade capacity.

| Vessel | Role | Strength | Limitation |
|---|---|---|---|
| Punt | Marsh channels and short crossings | Shallow draft, easy to beach | Very limited cargo and open-water safety |
| Fishing skiff | Near-shore work and small crews | Cheap, quick to handle | Poor range and low payload |
| Coastal sloop | General exploration and trade | Balanced sail plan and storage | Requires active sail handling |
| Cutter | Fast courier and patrol work | Good upwind performance | Tight cargo space |
| Small coaster | Cargo and settlement supply | High payload | Slow to turn and needs deeper water |
| Steam launch | Harbor work and short powered trips | Reliable in calm or contrary wind | Fuel and maintenance burden |
| Work barge | Heavy materials and machine parts | Large capacity and stable deck | Slow and route-limited |

A large ship is not automatically better. Draft, crew, repair access and route depth matter.

## Shared vessel data

Each vessel needs:
- Hull ID and hull condition.
- Length, beam, draft and displacement.
- Cargo mass, storage volume and deck load limits.
- Mast, sail area, rigging condition and reef states.
- Rudder authority and turning response.
- Anchor, mooring and repair fittings.
- Crew stations and required hands.
- Fuel store when powered.
- Current route, ownership and maintenance record.

## Navigation

Navigation is based on observation and instruments:
- Compass heading and deviation near iron.
- Charted depth and soundings.
- Tide tables and current direction.
- Wind direction and approximate strength.
- Lighthouse, beacon, hill and tower bearings.
- Weather visibility and cloud movement.
- Dead reckoning and estimated position.

Charts can be stale or incomplete. A player can update them with a lead line, landmarks, local knowledge and repeated crossings.

## Damage and maintenance

Damage is local and understandable:
- Hull leak rate depends on damage location and severity.
- Rigging damage reduces sail control.
- Rudder damage reduces steering authority.
- Engine damage affects thrust and reliability.
- Poor maintenance increases breakdown probability.

Repairs require plausible materials and tools. A patch is not equivalent to a full refit.

## Machine catalogue

| Machine | Power input | Work output | Primary components |
|---|---|---|---|
| Hand-cranked winch | Human effort | Pulls and lifts loads | Crank, axle, drum, ratchet, rope |
| Capstan | Crew effort | Turns a vertical drum | Drum, pawls, bars, deck foundation |
| Bilge pump | Human effort | Moves water from hull | Piston, valves, pipe, handle |
| Wind pump | Wind | Pumps water or drains a field | Rotor, gearing, crank, pump |
| Belt-driven saw bench | Human, wind or steam shaft | Cuts timber | Drive pulley, belt, arbor, saw, guard |
| Treadle lathe | Human effort | Rotates a workpiece | Flywheel, crank, bearings, spindle |
| Small steam plant | Fuel and water | Rotary shaft power | Boiler, valves, cylinder, flywheel, exhaust |
| Cargo lift | Human or shaft power | Raises cargo | Frame, pulley, cable, brake, platform |
| Press | Human or shaft power | Applies controlled force | Frame, screw or ram, platen |
| Shore signal lamp | Fuel or electrical power | Visual communication | Lamp, lens, shutter, mount |

## Engineering rules

A machine must expose:
1. **Input:** what powers it and at what rate.
2. **Transmission:** how power is moved or changed.
3. **Output:** what work it performs.
4. **Control:** how the player starts, stops, reverses or adjusts it.
5. **Safety:** guards, brakes, pressure relief and safe operating limits.
6. **Wear:** the parts that need lubrication, replacement or repair.

The first playable recipe is a simplified hand-cranked winch. The production version should separate its parts into individual inventory and placement objects.
