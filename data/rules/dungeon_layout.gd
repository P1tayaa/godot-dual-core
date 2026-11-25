class_name DungeonLayout
extends RefCounted
## Result of DungeonRules.generate(): which cells are floor, the rooms, where the explorer starts. Plain data, no
## nodes: the scene draws it, the tests read it.

var size: Vector2i
var seed_value: int
## One byte per cell, row by row: 1 floor, 0 rock.
var cells: PackedByteArray = PackedByteArray()
var rooms: Array[Rect2i] = []
var start: Vector2i


func _init(map_size: Vector2i, map_seed: int) -> void:
	size = map_size
	seed_value = map_seed
	cells.resize(map_size.x * map_size.y)


func in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size.x and cell.y < size.y


func is_floor(cell: Vector2i) -> bool:
	return in_bounds(cell) and cells[cell.y * size.x + cell.x] == 1


func set_floor(cell: Vector2i) -> void:
	cells[cell.y * size.x + cell.x] = 1


## Rock next to floor (8 neighbours): the walls worth drawing.
func is_wall(cell: Vector2i) -> bool:
	if is_floor(cell):
		return false
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if is_floor(cell + Vector2i(dx, dy)):
				return true
	return false
