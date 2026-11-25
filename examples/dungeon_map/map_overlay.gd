class_name DungeonMapOverlay
extends Control
## Drawn over the bottom map texture: the path still to walk, the goal and the explorer. Redraws only when
## show_state() is called (once per step), never per frame.

const PATH_COLOR: Color = Color(1.0, 0.706, 0.329)
const EXPLORER_COLOR: Color = Color(1.0, 1.0, 1.0)
const OUTLINE_COLOR: Color = Color(0.067, 0.075, 0.11)

var cell_px: float = 4.0
var _explorer: Vector2i = Vector2i.ZERO
var _path: Array[Vector2i] = []


func show_state(explorer: Vector2i, path: Array[Vector2i]) -> void:
	_explorer = explorer
	_path = path
	queue_redraw()


func _draw() -> void:
	var dot: Vector2 = Vector2(2.0, 2.0)
	for cell: Vector2i in _path:
		draw_rect(Rect2(_center(cell) - dot * 0.5, dot), PATH_COLOR)
	if not _path.is_empty():
		var goal: Rect2 = Rect2(Vector2(_path[-1]) * cell_px, Vector2.ONE * cell_px).grow(1.0)
		draw_rect(goal, PATH_COLOR, false, 1.0)
	var body: Rect2 = Rect2(Vector2(_explorer) * cell_px, Vector2.ONE * cell_px)
	draw_rect(body.grow(1.0), OUTLINE_COLOR)
	draw_rect(body, EXPLORER_COLOR)


func _center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * cell_px
