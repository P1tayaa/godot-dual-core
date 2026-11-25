class_name TestDungeon
extends TestCase
## BSP dungeon rules (data/rules/dungeon_rules.gd) and the dungeon_map example.

const CONFIG: DungeonConfig = preload("res://data/dungeon/dungeon_config.tres")


func test_same_seed_same_dungeon() -> void:
	var a: DungeonLayout = DungeonRules.generate(CONFIG, 42)
	var b: DungeonLayout = DungeonRules.generate(CONFIG, 42)
	var c: DungeonLayout = DungeonRules.generate(CONFIG, 43)
	ok(a.cells == b.cells, "seed 42 twice gives the same cells")
	ok(a.cells != c.cells, "seed 43 gives another dungeon")


func test_rooms_fit_and_never_overlap() -> void:
	for map_seed: int in [1, 7, 99, 12345]:
		var layout: DungeonLayout = DungeonRules.generate(CONFIG, map_seed)
		ok(layout.rooms.size() >= 6, "seed %d: at least 6 rooms (%d)" % [map_seed, layout.rooms.size()])
		var inner: Rect2i = Rect2i(Vector2i.ONE, CONFIG.size - Vector2i(2, 2))
		for i: int in layout.rooms.size():
			var room: Rect2i = layout.rooms[i]
			ok(inner.encloses(room), "seed %d: room %d inside the border" % [map_seed, i])
			ok(room.size.x >= CONFIG.min_room and room.size.y >= CONFIG.min_room, "seed %d: room %d big enough" % [map_seed, i])
			for j: int in range(i + 1, layout.rooms.size()):
				ok(not room.intersects(layout.rooms[j]), "seed %d: rooms %d and %d apart" % [map_seed, i, j])


func test_every_room_is_reachable() -> void:
	for map_seed: int in [1, 7, 99, 12345]:
		var layout: DungeonLayout = DungeonRules.generate(CONFIG, map_seed)
		var astar: AStarGrid2D = DungeonRules.make_astar(layout)
		for room: Rect2i in layout.rooms:
			var path: Array[Vector2i] = astar.get_id_path(layout.start, room.get_center())
			ok(not path.is_empty(), "seed %d: path to room at %s" % [map_seed, room.position])


func test_nearest_floor_from_rock() -> void:
	var layout: DungeonLayout = DungeonRules.generate(CONFIG, 1)
	eq(DungeonRules.nearest_floor(layout, layout.start, 3), layout.start, "floor cell is its own nearest")
	eq(DungeonRules.nearest_floor(layout, Vector2i(-20, -20), 3), Vector2i(-1, -1), "nothing near outside the map")


func test_explorer_walks_to_a_tapped_room() -> void:
	var scene: DungeonMap = add_scene(load("res://examples/dungeon_map/dungeon_map.tscn")) as DungeonMap
	await frames(2)
	var goal: Vector2i = scene.layout.rooms[1].get_center()
	ok(scene.walk_to(goal), "a path to room 1")
	ok(scene.is_walking(), "walking")
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = (Vector2(goal) + Vector2(0.5, 0.5)) * DungeonMap.MAP_CELL_PX
	(scene.get_node("%Map") as Control).gui_input.emit(touch)
	await scene.arrived
	eq(scene.explorer_cell, goal, "explorer reached the tapped cell")
	scene.reseed()
	eq(scene.explorer_cell, scene.layout.start, "new map puts the explorer at the start")
