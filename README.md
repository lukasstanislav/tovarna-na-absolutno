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

## Art guidelines

The game renders at a base resolution of 960x540 and scales it by whole
numbers (x2 at 1080p, x4 at 4K). Textures use nearest filtering, so pixel
art stays sharp.

Format: PNG with transparency, drawn as pixel art at the exact base size.

| Use | Size (base pixels) |
|---|---|
| Icon inline with text or in the top bar | 8x8 or 12x12 (the font is 8 px) |
| Build panel buttons, Help button | 16x16 |
| Buildings on the map | 32 px wide (one hex), may be taller, e.g. 32x48 |
| People | about 8x12, so 7 fit on one hex |

Rules:

- Draw at the final size. Do not downscale large images: pixels get blurred.
- Use whole, preferably even sizes, so nothing lands on half a pixel.
- No SVG. Godot rasterizes it once at import, so it scales like a PNG
  anyway and does not match the pixel art.
- Several icons in one sheet (a grid, e.g. 16x16 cells) are welcome; the game
  cuts them with `AtlasTexture`.
- Source files (`.aseprite`, `.kra`, `.psd`) may be committed too. They go
  through Git LFS like the PNGs. The game loads only the exported PNGs.
- Put art in `assets/`.

Known caveats:

- The UI font is a smooth (not pixel) font. Pixel icons next to it may look
  inconsistent; a pixel font may replace it later.
- At 1366x768 the game stays at x1, so 8 px icons are very small.

## License

Code: MIT, see `LICENSE`. Art, music and story: separate license, to be added.
