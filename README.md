# Továrna na absolutno

A single-player RTS based on Karel Čapek's novel *Továrna na absolutno*
(*The Absolute at Large*, 1922). You run MEAS, whose Karburátor reactors make
almost free energy - and release the Absolute, which turns your workers into
believers.

Status: early prototype, placeholder graphics.

## Requirements

- Godot 4.8 (standard build)
- Git LFS (`git lfs install` before cloning assets)

## Layout

- `sim/` - game simulation, plain GDScript, no scene tree dependencies
- `view/` - scenes and nodes that display the simulation and forward input
- `data/` - game data as `.tres` resources
- `i18n/` - translations (Czech, English)
- `tests/` - unit tests (GUT)
- `assets/` - art and audio (Git LFS)
- `docs/` - design documents

## License

Code: MIT, see `LICENSE`. Art, music and story: separate license, to be added.
