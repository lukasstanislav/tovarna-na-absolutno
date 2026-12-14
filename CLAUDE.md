# CLAUDE.md

## Project

Single-player RTS based on Karel Čapek's novel *Továrna na absolutno* (The Absolute at Large, 1922).
The player runs MEAS, a corporation whose Karburátor reactors produce almost free energy but also
release "the Absolute", which turns nearby people into believers. The economy itself is the threat:
more output means more Faith, and converted people leave, form cults and fight back.

Solo hobby project. Open source (MIT) from day one, later released on Steam.

Full game design: `docs/design.md` (written in Czech). Read it before changing game rules.

## How to work with me

- I am a programmer and want to write most of the game logic myself.
- Default: scaffold, explain, review and suggest. Do not implement whole features unless I ask.
- Keep changes small and focused. Explain trade-offs briefly.
- All code, comments, identifiers and commit messages in English.
- Player-facing text is never hardcoded. Use translation keys (Czech + English).
- Do not use long dashes in text or comments. Use a simple "-".

## Tech stack and decisions

- Engine: Godot 4.8 (pinned). Upgrade only on purpose, never mid-feature.
- Renderer: GL Compatibility (2D only, widest hardware support).
- Language: GDScript with static typing everywhere (typed vars, params, return types).
  Performance hot spots may later move to C++ via GDExtension.
- View: 2D isometric look using pointy-top hexes, slightly squashed.
- Tiles: 32x32 px (2:1 slanted edges, rows every 24 px). Base resolution 960x540,
  integer-scaled (x2 at 1080p, x4 at 4K). Stretch mode canvas_items with aspect expand:
  drawing happens at native resolution (sharp text), extra window space shows more map.
  Revisit stretch mode "viewport" if real pixel art needs a strict pixel grid.
- Map: hex grid in axial coordinates. Pathfinding via AStar2D with custom hex neighbors
  (AStarGrid2D does not support hexes).
- Architecture: simulation is separate from rendering.
  - Game state (people, Faith, economy, buildings) lives in plain GDScript classes,
    advanced on a fixed tick (10 ticks per second).
  - Godot nodes only display the state and forward player input as commands.
  - Simulation code must not depend on scene tree nodes. This keeps save/load, tests
    and replays simple.
- Game data: units, buildings, traits and prices as custom Resource classes saved as
  text `.tres` files. Balancing = editing data, not code.
- Localization: Czech and English from the start, via Godot translation files.
- Art: cubist pixel art inspired by Josef Čapek. Until then, colored placeholder shapes.
- Repo: GitHub, public. Git LFS for art and audio.
- License: code MIT. Art, music and story under a separate license (to be added).

## Core rules (summary, details in docs/design.md)

- Every person has Faith 0-100. Stages: calm (0-49), touched (50-99), converted (100).
- Running Karburátors emit a field. Faith rises inside it, faster near the reactor and
  faster for idle people. It falls outside fields, at home at night, near gendarmes
  and disbelievers.
- Traits (hidden at hire, revealed over time): leader (pulls Faith of others toward
  his own, around 50), disbeliever (10-20% of people, gains Faith slowly).
- Roles: worker, foreman (leads a team), gendarme (disbelievers only, does not work).
- Teams (foreman + workers) act as one unit and can be assigned jobs, e.g. a factory.
  Any person can be selected and sent anywhere. With an assignment, they return to it
  when nothing happens at the destination. Soldiers form squads without a foreman.
- Overproduction lowers prices. Throttling factories leaves workers idle, which raises Faith.
- Bigger factories need more energy and must stand closer to Karburátors.
- Day/night cycle of 10 minutes. Target match length 45-60 minutes.
- Everyone needs housing. Housing is the population cap.

## Naming (Czech design term -> code name)

| Czech | English / code |
|---|---|
| Víra | faith |
| Absolutno | absolute |
| Karburátor | karburator |
| Klidný / Zasažený / Obrácený | calm / touched / converted |
| Vůdce | leader |
| Nevěřící | disbeliever |
| Dělník | worker |
| Předák | foreman |
| Četník | gendarme |
| Sekta | cult |
| Nadvýroba | overproduction |
| Dílna / Továrna / Závod | workshop / factory / works |

## Current milestone

Prototype (4-6 weeks, placeholder graphics only). Goal: find out if managing the
Faith field is fun.

1. Hex map with camera.
2. One Karburátor with a Faith field and heatmap overlay.
3. Workers with Faith bars and the three stages.
4. Idle time raises Faith faster.
5. Leader and disbeliever traits.
6. One factory tier with a distance limit.
7. Simple price curve and throttling.

## Commands

Godot binary on macOS: `/Applications/Godot.app/Contents/MacOS/Godot` (alias it as `godot`).

- Open editor: `godot -e --path .`
- Run game: `godot --path .`
- Run unit tests headless: `godot --headless --path . -s addons/gut/gut_cmdln.gd`
  (config in `.gutconfig.json`, tests in `tests/unit/`, files named `test_*.gd`)

Static typing is enforced: `untyped_declaration` is an error in `project.godot`.
