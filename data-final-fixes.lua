-- Override Vulcanus so lava covers everything except islands around resource patches.
-- Pattern mirrors how Aquilo generates ice islands in its ammoniacal ocean.
--
-- Two-part approach:
--   1. Override vulcanus_elev to be negative everywhere except near resources/spawn.
--   2. Override lava/lava-hot tile autoplace to fire on elevation < 0 in ALL biomes.
--
-- The second part is necessary because the vanilla lava autoplace is biome-restricted:
-- lava_basalts_range only fires in the basalts sector, and lava_mountains_range creates
-- circular spot-noise pools in the mountains sector.  Without overriding autoplace, the
-- mountains and ashlands biome sectors would be solid land even with negative elevation.

data:extend({

  -- Large-scale shape noise for the spawn island.  At scale 1/120 each noise feature is
  -- ~120 tiles wide — comparable to the island radius — so it creates macro bays and
  -- peninsulas rather than fine edge crenellations.
  {
    type = "noise-expression",
    name = "vulcanus_allava_spawn_shape",
    expression = "0.1 * multioctave_noise{x = x, y = y,\z
                    seed0 = map_seed, seed1 = 72431,\z
                    octaves = 3, persistence = 0.5,\z
                    input_scale = 1/20, output_scale = 1}",
  },

  -- Land peak centered on spawn, sized to track resource islands at all ore size settings.
  --
  -- Resource island radius = (spot_radius + max_basement_radius) / 2
  --                        = (25 * ore_size + 128) / 2
  -- This is LINEAR in ore_size with a large constant offset (64), so it grows slowly.
  --
  -- Our previous sqrt(ore_size) had no baseline offset and therefore grew proportionally
  -- faster, causing the spawn island to outpace resource islands at large size settings.
  --
  -- Deriving a proportional formula (targeting spawn ≈ 0.5× resource at all sizes):
  --   spawn_radius = (25 * ore_size + 128) / 4
  --   D = spawn_radius / 0.379 ≈ 3 * distance / (50 * ore_size + 256)
  --
  -- At size=1: D≈102, spawn≈39 tiles (unchanged from before).
  -- At size=6: D≈185, spawn≈70 tiles; resource≈139 tiles → ratio stays ~0.5×.
  {
    type = "noise-expression",
    name = "vulcanus_allava_starting_island",
    expression = "0.629 - 3 * distance / (50 * control:tungsten_ore:size + 256)\z
                  + vulcanus_allava_spawn_shape",
  },

  -- Combined peak value at each resource spot location.
  -- All four expressions return positive values at their spots and -1 at the basement.
  {
    type = "noise-expression",
    name = "vulcanus_allava_resource_peaks",
    expression = "max(vulcanus_tungsten_ore_region,\z
                      vulcanus_coal_region,\z
                      vulcanus_calcite_region,\z
                      vulcanus_sulfuric_acid_region)",
  },

  -- Combined island peaks with carefully tuned offsets per island type:
  --
  -- Spawn island:  2.5 * (0.25 + starting_island)
  --   Zero-crossing: starting_island = 0.25 → d ≈ 39 tiles nominal
  --
  -- Resource islands:  2.5 * (1.0 + resource_peaks)
  --   The spot_noise baseline is -1 everywhere except near a spot.  The cone profile
  --   transitions linearly from the peak at the ore centre to -1 at maximum_spot_basement_radius
  --   (128 tiles).  Adding offset 1.0 means the zero-crossing of the island term sits at
  --   resource_peaks = -0.5, which maps to roughly halfway between the ore edge (25 tiles)
  --   and the basement (128 tiles) → ~76 tiles from the ore centre.  This gives ~50 tiles
  --   of non-ore land on all sides of a patch, so the resource never reaches the shoreline
  --   on more than one side.
  {
    type = "noise-expression",
    name = "vulcanus_allava_island_peaks",
    expression = "max(\z
      2.5 * (0.25 + vulcanus_allava_starting_island),\z
      2.5 * (1.0  + vulcanus_allava_resource_peaks))",
  },

  -- Fine-scale coastline noise applied to all island shores.
  -- At scale 1/40 each feature is ~40 tiles wide — small enough to create jagged edges
  -- without wholesale reshaping the island.  Amplitude 0.5 shifts the shoreline by ±~5
  -- tiles on resource islands and ±~10 tiles on the larger spawn island.
  {
    type = "noise-expression",
    name = "vulcanus_allava_coastline_noise",
    expression = "0.5 * multioctave_noise{x = x, y = y,\z
                    seed0 = map_seed, seed1 = 19827,\z
                    octaves = 4, persistence = 0.6,\z
                    input_scale = 1/40, output_scale = 1}",
  },

  -- OVERRIDE: replace the vanilla vulcanus_elev with a lava-first elevation.
  --
  -- base_elevation (-10) puts the whole map 10 units below the lava/land boundary.
  -- island_contribution multiplies the island peaks by 8:
  --   open ocean:           8 * 0      =   0  → elevation -10       → lava
  --   resource island edge: 8 * 1.25   =  10  → elevation   0       → shoreline
  --   resource patch centre:8 * 5      =  40  → elevation +30       → solid land
  --   spawn island edge:    8 * 1.25   =  10  → elevation   0       → shoreline
  --   spawn island centre:  8 * 3.125  =  25  → elevation +15       → solid land
  -- coastline_noise adds ±~0.5 units of fine jitter on top.
  --
  -- Biome expressions (basalts/mountains/ashlands) are untouched; islands in each sector
  -- naturally inherit the appropriate tile palette from those expressions.
  -- Cliffs require elevation ≥ 70; our islands peak at ~30, so none generate.
  {
    type = "noise-expression",
    name = "vulcanus_elev",
    expression = "base_elevation\z
                  + island_contribution\z
                  + vulcanus_allava_coastline_noise",
    local_expressions = {
      base_elevation      = "-10",
      island_contribution = "8 * vulcanus_allava_island_peaks",
    },
  },

})

-- Override lava tile autoplace to cover all biomes based purely on elevation.
-- Vanilla lava_basalts_range and lava_mountains_range are biome-scoped, meaning
-- lava only appeared in ~1/3 of the map.  We replace both with a universal check.
--
-- lava:     appears where elevation <  0 (includes all shoreline shallows)
-- lava-hot: appears where elevation < -5 (deep ocean, further from islands)
-- The ~5-unit band between them creates a subtle shallow/deep visual gradient.
data.raw["tile"]["lava"].autoplace.probability_expression = "100 * (elevation < 0)"
data.raw["tile"]["lava-hot"].autoplace.probability_expression = "100 * (elevation < -5)"

-- Allow elevated rail supports to be placed directly on lava (no foundation required).
-- The lava tile's collision_mask has layers.rail = true, which specifically blocks rail
-- support placement. Removing it from both lava tile variants lifts that restriction.
for _, tile_name in pairs({"lava", "lava-hot"}) do
  local tile = data.raw["tile"][tile_name]
  if tile and tile.collision_mask and tile.collision_mask.layers then
    tile.collision_mask.layers["rail"] = nil
  end
end
