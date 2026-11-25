# Dungeon map

A seeded dungeon on two screens.

- Top: the explorer up close, Kenney Tiny Dungeon tiles on one `TileMapLayer` (walls only where rock touches
  floor), a chest in every room but the first. The camera follows the explorer.
- Bottom: the whole map, 80 x 48 cells drawn as one 80 x 48 texture scaled 4x. Tap a spot: the explorer walks
  there along an `AStarGrid2D` path (a tap on rock goes to the nearest floor). The orange dots are the path left.

Controls: tap the map, D-pad steps one cell, A walks to the next room, Y / C or "New map" rolls a new seed,
Start / H goes back to the launcher.

## How it is built

- `data/rules/dungeon_rules.gd`: binary space partition. Cut the map in two (across the long side) until
  `max_depth` or `min_leaf`, one room per last part, then join siblings with an L corridor on the way back up.
  The tree makes every room reachable. Pure functions, tested in `tests/test_dungeon.gd`.
- `data/dungeon/dungeon_config.tres`: map size, depth, smallest part and room, first seed.
- `dungeon_map.gd`: builds the tiles and the map texture once per seed. Both screens are `ON_CHANGE`:
  `_process` only runs while the explorer walks, nothing redraws while it stands still.
