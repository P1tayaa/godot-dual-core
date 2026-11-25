class_name DungeonRules
extends RefCounted
## Seeded BSP dungeon: cut the map in two again and again (binary space partition), put one room in each last part,
## then join sibling parts with an L-shaped corridor on the way back up. The tree guarantees every room is reachable.
## Pure functions: same config and seed, same dungeon.


static func generate(config: DungeonConfig, map_seed: int) -> DungeonLayout:
	var layout: DungeonLayout = DungeonLayout.new(config.size, map_seed)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = map_seed
	# One cell of rock all around the map.
	var area: Rect2i = Rect2i(Vector2i.ONE, config.size - Vector2i(2, 2))
	_split(area, config.max_depth, config, rng, layout)
	layout.start = layout.rooms[0].get_center()
	return layout


## A* over the floor, 4 directions (no corner cutting through walls).
static func make_astar(layout: DungeonLayout) -> AStarGrid2D:
	var astar: AStarGrid2D = AStarGrid2D.new()
	astar.region = Rect2i(Vector2i.ZERO, layout.size)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	astar.update()
	for y: int in layout.size.y:
		for x: int in layout.size.x:
			var cell: Vector2i = Vector2i(x, y)
			if not layout.is_floor(cell):
				astar.set_point_solid(cell)
	return astar


## The floor cell nearest to `cell` within `radius` (a tap on a wall still goes somewhere), or (-1, -1).
static func nearest_floor(layout: DungeonLayout, cell: Vector2i, radius: int) -> Vector2i:
	var best: Vector2i = Vector2i(-1, -1)
	var best_distance: int = radius * radius + 1
	for dy: int in range(-radius, radius + 1):
		for dx: int in range(-radius, radius + 1):
			var candidate: Vector2i = cell + Vector2i(dx, dy)
			var distance: int = dx * dx + dy * dy
			if distance < best_distance and layout.is_floor(candidate):
				best = candidate
				best_distance = distance
	return best


## Returns a cell inside the rooms of `area`, used to join it to its sibling.
static func _split(area: Rect2i, depth: int, config: DungeonConfig, rng: RandomNumberGenerator,
		layout: DungeonLayout) -> Vector2i:
	var can_cut_x: bool = area.size.x >= config.min_leaf * 2
	var can_cut_y: bool = area.size.y >= config.min_leaf * 2
	if depth == 0 or not (can_cut_x or can_cut_y):
		return _carve_room(area, config, rng, layout)
	# Cut across the long side, so parts stay roughly square.
	var cut_x: bool = can_cut_x and (not can_cut_y or area.size.x > area.size.y or
			(area.size.x == area.size.y and rng.randf() < 0.5))
	var first: Rect2i = area
	var second: Rect2i = area
	if cut_x:
		var at: int = rng.randi_range(config.min_leaf, area.size.x - config.min_leaf)
		first.size.x = at
		second.position.x += at
		second.size.x -= at
	else:
		var at: int = rng.randi_range(config.min_leaf, area.size.y - config.min_leaf)
		first.size.y = at
		second.position.y += at
		second.size.y -= at
	var a: Vector2i = _split(first, depth - 1, config, rng, layout)
	var b: Vector2i = _split(second, depth - 1, config, rng, layout)
	_carve_corridor(a, b, rng.randf() < 0.5, layout)
	return a if rng.randf() < 0.5 else b


## A room inside `area` with one cell of rock on each side (so neighbouring rooms never touch).
static func _carve_room(area: Rect2i, config: DungeonConfig, rng: RandomNumberGenerator,
		layout: DungeonLayout) -> Vector2i:
	var max_size: Vector2i = area.size - Vector2i(2, 2)
	var room_size: Vector2i = Vector2i(
		rng.randi_range(mini(config.min_room, max_size.x), max_size.x),
		rng.randi_range(mini(config.min_room, max_size.y), max_size.y),
	)
	var room_position: Vector2i = area.position + Vector2i.ONE + Vector2i(
		rng.randi_range(0, max_size.x - room_size.x),
		rng.randi_range(0, max_size.y - room_size.y),
	)
	var room: Rect2i = Rect2i(room_position, room_size)
	for y: int in range(room.position.y, room.end.y):
		for x: int in range(room.position.x, room.end.x):
			layout.set_floor(Vector2i(x, y))
	layout.rooms.append(room)
	return room.get_center()


static func _carve_corridor(from: Vector2i, to: Vector2i, horizontal_first: bool, layout: DungeonLayout) -> void:
	var corner: Vector2i = Vector2i(to.x, from.y) if horizontal_first else Vector2i(from.x, to.y)
	_carve_line(from, corner, layout)
	_carve_line(corner, to, layout)


static func _carve_line(from: Vector2i, to: Vector2i, layout: DungeonLayout) -> void:
	var step: Vector2i = (to - from).sign()
	var cell: Vector2i = from
	layout.set_floor(cell)
	while cell != to:
		cell += step
		layout.set_floor(cell)
