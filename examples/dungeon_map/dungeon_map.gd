class_name DungeonMap
extends DualScene
## Showcase: a seeded BSP dungeon (data/rules/dungeon_rules.gd). Top: the explorer up close on a TileMapLayer of
## Kenney Tiny Dungeon tiles, the camera follows. Bottom: the whole map as one small texture (one pixel per cell,
## scaled up), tap it and the explorer walks there along an A* path. D-pad steps, A walks to the next room, Y / C or
## the button rolls a new seed. Both screens are ON_CHANGE: nothing redraws while the explorer stands still.

signal arrived(cell: Vector2i)

const CONFIG: DungeonConfig = preload("res://data/dungeon/dungeon_config.tres")
const TILE: int = 16
const STEP_TIME: float = 0.08
const SOURCE: int = 0
## Bottom map: pixels per cell (80 x 48 cells fill 320 x 192 between the hint strip and the button bar).
const MAP_CELL_PX: float = 4.0
const FLOOR_TILES: Array[Vector2i] = [Vector2i(1, 4), Vector2i(0, 4)]
const WALL_TILE: Vector2i = Vector2i(4, 3)
const CHEST_TILE: Vector2i = Vector2i(5, 7)
const ROCK_COLOR: Color = Color(0.067, 0.075, 0.11)
const WALL_COLOR: Color = Color(0.42, 0.45, 0.58)
const FLOOR_COLOR: Color = Color(0.85, 0.62, 0.38)
const CHEST_COLOR: Color = Color(1.0, 0.851, 0.333)
const STEPS: Dictionary[StringName, Vector2i] = {
	&"ui_left": Vector2i.LEFT, &"ui_right": Vector2i.RIGHT, &"ui_up": Vector2i.UP, &"ui_down": Vector2i.DOWN,
}

var layout: DungeonLayout
var explorer_cell: Vector2i = Vector2i.ZERO
var _astar: AStarGrid2D
var _path: Array[Vector2i] = []
var _step_left: float = 0.0
var _next_room: int = 1

@onready var _floor: TileMapLayer = %Floor
@onready var _props: TileMapLayer = %Props
@onready var _explorer: Sprite2D = %Explorer
@onready var _camera: Camera2D = %Camera
@onready var _map: TextureRect = %Map
@onready var _overlay: DungeonMapOverlay = %Overlay
@onready var _seed_label: Label = %Seed


func _ready() -> void:
	super._ready()
	%Reseed.pressed.connect(reseed)
	_map.gui_input.connect(_on_map_input)
	_overlay.cell_px = MAP_CELL_PX
	_camera.limit_right = CONFIG.size.x * TILE
	_camera.limit_bottom = CONFIG.size.y * TILE
	set_process(false)
	build(CONFIG.first_seed)


## Generates and draws the dungeon of `map_seed`, explorer in the first room.
func build(map_seed: int) -> void:
	layout = DungeonRules.generate(CONFIG, map_seed)
	_astar = DungeonRules.make_astar(layout)
	_path.clear()
	_next_room = 1
	set_process(false)
	_paint_tiles()
	_paint_map()
	explorer_cell = layout.start
	_explorer.position = Vector2(explorer_cell * TILE)
	_camera.reset_smoothing()
	_seed_label.text = tr("DUNGEON_SEED") % [map_seed, layout.rooms.size()]
	_refresh()


func reseed() -> void:
	build(randi_range(1, 99999))


## Starts walking to `cell` (or the floor nearest to it). False when there is nowhere to go.
func walk_to(cell: Vector2i) -> bool:
	var goal: Vector2i = cell if layout.is_floor(cell) else DungeonRules.nearest_floor(layout, cell, 3)
	if goal.x < 0:
		return false
	var path: Array[Vector2i] = _astar.get_id_path(explorer_cell, goal)
	if path.is_empty():
		return false
	path.remove_at(0) # the cell we stand on
	_path = path
	_step_left = STEP_TIME
	set_process(not _path.is_empty())
	_refresh()
	if _path.is_empty():
		arrived.emit(explorer_cell)
	return true


func is_walking() -> bool:
	return not _path.is_empty()


func _process(delta: float) -> void:
	_step_left -= delta
	while _step_left <= 0.0 and not _path.is_empty():
		explorer_cell = _path.pop_front()
		_step_left += STEP_TIME
		_overlay.show_state(explorer_cell, _path)
		request_redraw(Screen.BOTTOM)
	if _path.is_empty():
		set_process(false)
		_explorer.position = Vector2(explorer_cell * TILE)
		request_redraw(Screen.TOP)
		arrived.emit(explorer_cell)
		return
	var t: float = 1.0 - _step_left / STEP_TIME
	_explorer.position = Vector2(explorer_cell * TILE).lerp(Vector2(_path[0] * TILE), t)
	request_redraw(Screen.TOP)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_mode"):
		reseed()
		return
	if event.is_action_pressed("ui_accept"):
		walk_to(layout.rooms[_next_room % layout.rooms.size()].get_center())
		_next_room += 1
		return
	if is_walking():
		return
	for action: StringName in STEPS:
		if event.is_action_pressed(action, true):
			var next: Vector2i = explorer_cell + STEPS[action]
			if layout.is_floor(next):
				walk_to(next)
			return


func _on_map_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
		return
	var at: Vector2 = (event as InputEventScreenTouch).position
	if walk_to(Vector2i(at / MAP_CELL_PX)):
		Input.vibrate_handheld(15)


## Floor everywhere it is floor, brick only on rock that touches floor, a chest in every room but the first.
func _paint_tiles() -> void:
	_floor.clear()
	_props.clear()
	for y: int in layout.size.y:
		for x: int in layout.size.x:
			var cell: Vector2i = Vector2i(x, y)
			if layout.is_floor(cell):
				_floor.set_cell(cell, SOURCE, FLOOR_TILES[1 if (x * 7 + y * 13) % 5 == 0 else 0])
			elif layout.is_wall(cell):
				_floor.set_cell(cell, SOURCE, WALL_TILE)
	for i: int in range(1, layout.rooms.size()):
		_props.set_cell(layout.rooms[i].position, SOURCE, CHEST_TILE)


## The whole map as one texture, one pixel per cell (the TextureRect scales it with nearest filtering).
func _paint_map() -> void:
	var image: Image = Image.create_empty(layout.size.x, layout.size.y, false, Image.FORMAT_RGBA8)
	image.fill(ROCK_COLOR)
	for y: int in layout.size.y:
		for x: int in layout.size.x:
			var cell: Vector2i = Vector2i(x, y)
			if layout.is_floor(cell):
				image.set_pixelv(cell, FLOOR_COLOR)
			elif layout.is_wall(cell):
				image.set_pixelv(cell, WALL_COLOR)
	for i: int in range(1, layout.rooms.size()):
		image.set_pixelv(layout.rooms[i].position, CHEST_COLOR)
	_map.texture = ImageTexture.create_from_image(image)


func _refresh() -> void:
	_overlay.show_state(explorer_cell, _path)
	request_redraw(Screen.TOP)
	request_redraw(Screen.BOTTOM)
