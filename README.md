# Vulcanus All Lava

A Factorio Space Age mod that overhauls Vulcanus world generation. Instead of the default mixed terrain, the entire planet becomes a lava ocean — with volcanic islands rising up around each resource patch, mirroring how Aquilo generates ice islands in its ammoniacal ocean.

## What it does

- **Lava everywhere.** The whole map defaults to lava. Lava and lava-hot tiles are placed purely based on elevation, not biome, so all sectors (basalts, mountains, ashlands) are covered uniformly.
- **Resource islands.** Tungsten ore, coal, calcite, and sulfuric acid geyser patches each generate a natural-looking island around them.
- **Spawn island.** The starting area generates as its own island, sized at roughly the same size as any other resource island. It scales proportionally with the tungsten ore size map generation slider.
- **Organic coastlines.** Both the spawn island and resource islands have multi-octave noise applied to their shores, producing bays and peninsulas rather than circular blobs.
- **Elevated rail supports on lava.** The vanilla game blocks rail support placement on lava tiles. This mod removes that restriction so you can build elevated rail networks across the lava ocean without needing foundations under every support.

## Compatibility

- Requires **Space Age** DLC.
- Factorio 2.0+.
- Changes are applied in `data-final-fixes`, so they should be compatible with most other mods.

## Map generation settings

The **Tungsten Ore Size** slider (under Resource settings) affects both resource island size and spawn island size proportionally. Richness only affects ore yield, not island footprint.
