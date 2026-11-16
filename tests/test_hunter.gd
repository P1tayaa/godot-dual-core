class_name TestHunter
extends TestCase
## Hunter example: pillars and room edges are solid for the player and for shots.

const SCENE: PackedScene = preload("res://examples/hunter/hunter.tscn")


## One pillar straight ahead of the player (who looks along -z), every other pillar out of the way.
func _lane(hunter: Hunter, pillar_z: float) -> StaticBody3D:
	for i: int in hunter._pillars.size():
		hunter._pillars[i].position = Vector3(40.0 + i * 3.0, -20.0, 0.0)
	var pillar: StaticBody3D = hunter._pillars[0]
	pillar.position = Vector3(0.0, Hunter.PILLAR_SIZE.y / 2.0, pillar_z)
	hunter._player.position = Vector3(0.0, 1.5, 0.0)
	hunter._yaw = 0.0
	hunter._pitch = 0.0
	return pillar


func test_room_is_solid() -> void:
	var hunter: Hunter = add_scene(SCENE) as Hunter
	await frames(2)
	eq(hunter._pillars.size(), Hunter.PILLAR_COUNT, "all pillars")
	for pillar: StaticBody3D in hunter._pillars:
		ok(Vector2(pillar.position.x, pillar.position.z).length() >= Hunter.START_CLEAR, "start point clear")
	var bodies: int = 0
	for child: Node in hunter.get_node("%World").get_children():
		if child is StaticBody3D:
			bodies += 1
	eq(bodies, Hunter.PILLAR_COUNT + 4 + Hunter.TARGET_COUNT, "pillars, four walls and targets are bodies")


func test_pillar_stops_the_shot() -> void:
	var hunter: Hunter = add_scene(SCENE) as Hunter
	await frames(2)
	_lane(hunter, -5.0)
	hunter._targets[0].position = Vector3(0.0, 1.5, -10.0)
	await physics_frames(3)
	hunter._fire_queued = true
	await physics_frames(3)
	eq(hunter._hits, 0, "target behind the pillar not hit")
	hunter._pillars[0].position = Vector3(60.0, -20.0, 0.0)
	await physics_frames(3)
	hunter._fire_queued = true
	await physics_frames(3)
	eq(hunter._hits, 1, "same shot with the pillar gone hits")


func test_player_cannot_walk_through_a_pillar() -> void:
	var hunter: Hunter = add_scene(SCENE) as Hunter
	await frames(2)
	var pillar: StaticBody3D = _lane(hunter, -3.0)
	await physics_frames(2)
	Input.action_press("ui_up")
	await physics_frames(90)
	Input.action_release("ui_up")
	var limit: float = pillar.position.z + Hunter.PILLAR_SIZE.z / 2.0 + 0.35
	ok(hunter._player.position.z > limit, "stopped in front of the pillar (z %.2f)" % hunter._player.position.z)


func test_room_edge_stops_the_player() -> void:
	var hunter: Hunter = add_scene(SCENE) as Hunter
	await frames(2)
	_lane(hunter, 50.0)
	hunter._yaw = PI / 2.0 # facing -x
	await physics_frames(2)
	Input.action_press("ui_up")
	await physics_frames(240)
	Input.action_release("ui_up")
	ok(hunter._player.position.x > -Hunter.ROOM_HALF - 0.1, "inside the room (x %.2f)" % hunter._player.position.x)


func _drag(relative: Vector2) -> InputEventScreenDrag:
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.relative = relative
	return drag


func test_aim_toggles() -> void:
	var hunter: Hunter = add_scene(SCENE) as Hunter
	await frames(2)
	hunter._on_pad_input(_drag(Vector2(-50.0, 0.0)), hunter._use_pad)
	ok(hunter._yaw > 0.0, "bottom pad aims by default")
	var yaw: float = hunter._yaw
	hunter._on_pad_input(_drag(Vector2(-50.0, 0.0)), hunter._use_top)
	eq(hunter._yaw, yaw, "top pad off by default")
	hunter._use_top.button_pressed = true
	hunter._on_pad_input(_drag(Vector2(-50.0, 0.0)), hunter._use_top)
	ok(hunter._yaw > yaw, "top pad aims once on")
	yaw = hunter._yaw
	Input.action_press("aim_left")
	await frames(5)
	Input.action_release("aim_left")
	ok(hunter._yaw > yaw, "right stick turns left")
	hunter._use_stick.button_pressed = false
	yaw = hunter._yaw
	Input.action_press("aim_left")
	await frames(5)
	Input.action_release("aim_left")
	eq(hunter._yaw, yaw, "right stick off")
	hunter._turn(0.0, 10.0)
	eq(hunter._pitch, Hunter.PITCH_LIMIT, "pitch clamped")


func test_top_screen_drag_aims() -> void:
	var hunter: Hunter = add_scene(SCENE) as Hunter
	await frames(2)
	hunter._use_top.button_pressed = true
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = Vector2(200, 120)
	hunter.top_viewport.push_input(touch)
	var drag: InputEventScreenDrag = _drag(Vector2(-40.0, 0.0))
	drag.position = Vector2(160, 120)
	hunter.top_viewport.push_input(drag)
	await frames(1)
	ok(hunter._yaw > 0.0, "drag pushed into the top viewport turns (yaw %.3f)" % hunter._yaw)


## The Android second display sends raw touches; its drags must carry relative motion for the top pad to aim.
func test_second_display_drag_aims() -> void:
	var hunter: Hunter = add_scene(SCENE) as Hunter
	await frames(2)
	hunter._use_top.button_pressed = true
	var display: AndroidDisplay = AndroidDisplay.new()
	display._scene = hunter
	display._screen = DualScene.Screen.TOP
	display._on_second_touch(AndroidDisplay.TOUCH_DOWN, 0, 200.0, 120.0)
	display._on_second_touch(AndroidDisplay.TOUCH_MOVE, 0, 100.0, 120.0)
	display._on_second_touch(AndroidDisplay.TOUCH_UP, 0, 100.0, 120.0)
	display.free()
	await frames(1)
	ok(hunter._yaw > 0.0, "drag left on the top display turns left (yaw %.3f)" % hunter._yaw)
