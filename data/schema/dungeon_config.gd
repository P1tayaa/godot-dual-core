class_name DungeonConfig
extends Resource
## Knobs of the BSP dungeon generator (data/rules/dungeon_rules.gd). Sizes are in cells.

## Whole map, border walls included.
@export var size: Vector2i = Vector2i(80, 48)
## How many times the space is cut in two at most (2^depth rooms at most).
@export_range(1, 8) var max_depth: int = 5
## A part is never cut below this width or height.
@export var min_leaf: int = 9
## Smallest room side.
@export var min_room: int = 4
## Seed of the first dungeon (the reseed button rolls a new one).
@export var first_seed: int = 1
