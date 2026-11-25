class_name Hunter
extends DualScene
## Metroid Prime Hunters layout: first person 3D on top, 2D radar on the bottom that is also the aim pad.
## Drag on the bottom screen to look, tap (or A) to fire, left stick / arrows to move.
## Pillars and the room edges are solid: the player slides along them and shots stop on them.
## The toggles at the bottom pick what aims, in any mix: the bottom pad, a drag on the top screen, the gyroscope,
## the right stick.
## Performance: the pillars are one MultiMesh (one draw call), the bottom screen is ON_CHANGE and the radar redraws
## only on a frame where the player moved or turned, or a target went down.

const TARGET_COUNT: int = 8
const ROOM_HALF: float = 18.0
const MOVE_SPEED: float = 6.0
const LOOK_SPEED: float = 0.006 # radians per pixel dragged
const TAP_MAX_TIME: float = 0.2
const TAP_MAX_MOVE: float = 6.0
const PILLAR_COUNT: int = 16
const PILLAR_SIZE: Vector3 = Vector3(1.5, 6.0, 1.5)
## No pillar this close to the start point; no target this close to a pillar (x/z distance).
const START_CLEAR: float = 3.0
const TARGET_CLEAR: float = 1.5
const WALL_HEIGHT: float = 6.0
const FLASH_TIME: float = 0.15
const PITCH_LIMIT: float = 1.2
const STICK_SPEED: float = 2.5 # radians per second at full tilt
const STICK_DEADZONE: float = 0.2
const GYRO_GAIN: float = 1.5 # view radians per device radian
const GYRO_DEADZONE: float = 0.03 # radians per second, hides sensor noise
## Flip these if the gyroscope turns the view the wrong way on a device.
const GYRO_YAW_SIGN: float = 1.0
const GYRO_PITCH_SIGN: float = 1.0

var _yaw: float = 0.0
var _pitch: float = 0.0
var _targets: Array[StaticBody3D] = []
var _pillars: Array[StaticBody3D] = []
var _pillar_positions: PackedVector3Array = []
var _flash_mesh: SphereMesh
var _target_positions: PackedVector3Array = []
var _hits: int = 0
var _fire_queued: bool = false
var _touch_start: Vector2 = Vector2.ZERO
var _touch_time: float = 0.0
## Something the radar shows changed since its last redraw.
var _radar_dirty: bool = true
var _radar_position: Vector3 = Vector3.INF
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _world: Node3D = %World
@onready var _player: CharacterBody3D = %Player
@onready var _camera: Camera3D = %Camera
@onready var _radar: HunterRadar = %Radar
@onready var _score: Label = %Score
@onready var _top_pad: Control = %TopPad
@onready var _use_pad: Button = %UsePad
@onready var _use_top: Button = %UseTop
@onready var _use_gyro: Button = %UseGyro
@onready var _use_stick: Button = %UseStick


func _ready() -> void:
	super._ready()
	_rng.seed = 42
	_build_room()
	_radar.gui_input.connect(_on_pad_input.bind(_use_pad))
	_top_pad.gui_input.connect(_on_pad_input.bind(_use_top))
	_refresh_score()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		_fire_queued = true


func _process(delta: float) -> void:
	if _use_stick.button_pressed:
		var stick: Vector2 = Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", STICK_DEADZONE)
		_turn(-stick.x * STICK_SPEED * delta, -stick.y * STICK_SPEED * delta)
	if _use_gyro.button_pressed:
		_turn_by_gyro(delta)
	_player.rotation.y = _yaw
	_camera.rotation.x = _pitch
	if not _player.position.is_equal_approx(_radar_position):
		_radar_position = _player.position
		_radar_dirty = true
	if not _radar_dirty:
		return
	_radar_dirty = false
	_radar.show_state(_player.position, -_yaw, _target_positions, _pillar_positions)
	request_redraw(Screen.BOTTOM)


func _physics_process(_delta: float) -> void:
	var stick: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	_player.velocity = Basis(Vector3.UP, _yaw) * Vector3(stick.x, 0.0, stick.y) * MOVE_SPEED
	_player.move_and_slide() # slides along pillars and the room walls
	if _fire_queued:
		_fire_queued = false
		_fire()


## The shot stops on the first thing it meets: a pillar, a wall or a target.
func _fire() -> void:
	Input.vibrate_handheld(20)
	var from: Vector3 = _camera.global_position
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from - _camera.global_basis.z * 60.0)
	query.exclude = [_player.get_rid()]
	var hit: Dictionary = top_viewport.find_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	_flash(hit["position"])
	var body: StaticBody3D = hit["collider"] as StaticBody3D
	var index: int = _targets.find(body)
	if index < 0:
		return
	_targets.remove_at(index)
	_target_positions.remove_at(index)
	body.queue_free()
	_hits += 1
	_radar_dirty = true
	Input.vibrate_handheld(80)
	_refresh_score()


## Both screens are touch pads: a drag aims when the pad's toggle is on, a tap always fires.
func _on_pad_input(event: InputEvent, toggle: Button) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	if event is InputEventScreenDrag:
		if toggle.button_pressed:
			var drag: InputEventScreenDrag = event as InputEventScreenDrag
			_turn(-drag.relative.x * LOOK_SPEED, -drag.relative.y * LOOK_SPEED)
	elif event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			_touch_start = touch.position
			_touch_time = now
		elif now - _touch_time < TAP_MAX_TIME and touch.position.distance_to(_touch_start) < TAP_MAX_MOVE:
			_fire_queued = true


func _turn(yaw: float, pitch: float) -> void:
	if yaw == 0.0 and pitch == 0.0:
		return
	_yaw += yaw
	_pitch = clampf(_pitch + pitch, -PITCH_LIMIT, PITCH_LIMIT)
	_radar_dirty = true


## Yaw follows the turn around the real vertical (from gravity), so it works however the device is tilted;
## pitch follows the turn around the device's left-right axis. Rates are counter-clockwise positive and gravity
## points down, so turning left (counter-clockwise seen from above) is a negative rate along gravity.
func _turn_by_gyro(delta: float) -> void:
	var rate: Vector3 = _gyro_in_screen_axes()
	var gravity: Vector3 = Input.get_gravity()
	var yaw_rate: float = rate.y
	if gravity.length() > 1.0:
		yaw_rate = -rate.dot(gravity.normalized())
	var pitch_rate: float = rate.x
	if absf(yaw_rate) < GYRO_DEADZONE:
		yaw_rate = 0.0
	if absf(pitch_rate) < GYRO_DEADZONE:
		pitch_rate = 0.0
	_turn(yaw_rate * GYRO_YAW_SIGN * GYRO_GAIN * delta, pitch_rate * GYRO_PITCH_SIGN * GYRO_GAIN * delta)


## The RG DS gyroscope chip sits turned 90 degrees from the accelerometer: its x is the screen's y and its y the
## screen's -x. This turns it back into the screen axes that gravity uses (x right, y up, z out of the screen).
# TODO: per-device sensor axes belong in the addon's DeviceProfile once a second device is measured.
func _gyro_in_screen_axes() -> Vector3:
	var raw: Vector3 = Input.get_gyroscope()
	return Vector3(raw.y, -raw.x, raw.z)


func _refresh_score() -> void:
	_score.text = tr("HUNTER_SCORE") % [_hits, TARGET_COUNT]


## A small bright flash where a shot hit.
func _flash(at: Vector3) -> void:
	var flash: MeshInstance3D = MeshInstance3D.new()
	flash.mesh = _flash_mesh
	flash.position = at
	_world.add_child(flash)
	var tween: Tween = flash.create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE * 0.2, FLASH_TIME)
	tween.tween_callback(flash.queue_free)


func _build_room() -> void:
	var world: Node3D = _world
	var pillar_mesh: BoxMesh = BoxMesh.new()
	pillar_mesh.size = PILLAR_SIZE
	var stone: StandardMaterial3D = StandardMaterial3D.new()
	stone.albedo_color = Color(0.35, 0.38, 0.5)
	pillar_mesh.material = stone
	var pillar_shape: BoxShape3D = BoxShape3D.new()
	pillar_shape.size = PILLAR_SIZE
	var pillar_multimesh: MultiMesh = MultiMesh.new()
	pillar_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	pillar_multimesh.mesh = pillar_mesh
	pillar_multimesh.instance_count = PILLAR_COUNT
	while _pillars.size() < PILLAR_COUNT:
		var at: Vector3 = Vector3(_rng.randf_range(-ROOM_HALF, ROOM_HALF), PILLAR_SIZE.y / 2.0,
			_rng.randf_range(-ROOM_HALF, ROOM_HALF))
		if Vector2(at.x, at.z).length() < START_CLEAR:
			continue
		# Collision only: every pillar is drawn by the one MultiMesh below.
		var pillar: StaticBody3D = _solid(pillar_shape, null)
		pillar.position = at
		world.add_child(pillar)
		pillar_multimesh.set_instance_transform(_pillars.size(), Transform3D(Basis.IDENTITY, at))
		_pillars.append(pillar)
		_pillar_positions.append(at)
	var pillar_view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	pillar_view.multimesh = pillar_multimesh
	world.add_child(pillar_view)
	# Room edges: invisible walls.
	var wall_shape: BoxShape3D = BoxShape3D.new()
	wall_shape.size = Vector3(ROOM_HALF * 2.0 + 2.0, WALL_HEIGHT, 1.0)
	for side: int in 4:
		var wall: StaticBody3D = _solid(wall_shape, null)
		wall.rotation.y = side * PI / 2.0
		wall.position = Basis(Vector3.UP, side * PI / 2.0) * Vector3(0.0, WALL_HEIGHT / 2.0, ROOM_HALF + 0.5)
		world.add_child(wall)
	_flash_mesh = SphereMesh.new()
	_flash_mesh.radius = 0.2
	_flash_mesh.height = 0.4
	var spark: StandardMaterial3D = StandardMaterial3D.new()
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.albedo_color = Color(1, 0.85, 0.4)
	_flash_mesh.material = spark
	var target_mesh: SphereMesh = SphereMesh.new()
	target_mesh.radius = 0.6
	target_mesh.height = 1.2
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.albedo_color = Color(1, 0.35, 0.3)
	glow.emission_enabled = true
	glow.emission = Color(1, 0.2, 0.1)
	target_mesh.material = glow
	var target_shape: SphereShape3D = SphereShape3D.new()
	target_shape.radius = 0.6
	for i: int in TARGET_COUNT:
		var target: StaticBody3D = StaticBody3D.new()
		var mesh: MeshInstance3D = MeshInstance3D.new()
		mesh.mesh = target_mesh
		target.add_child(mesh)
		var shape: CollisionShape3D = CollisionShape3D.new()
		shape.shape = target_shape
		target.add_child(shape)
		target.position = _clear_spot()
		world.add_child(target)
		_targets.append(target)
		_target_positions.append(target.position)


## A target position not inside or against a pillar.
func _clear_spot() -> Vector3:
	var at: Vector3 = Vector3.ZERO
	for attempt: int in 100:
		at = Vector3(_rng.randf_range(-ROOM_HALF + 1.0, ROOM_HALF - 1.0), _rng.randf_range(1.0, 3.0),
			_rng.randf_range(-ROOM_HALF + 1.0, ROOM_HALF - 1.0))
		var clear: bool = true
		for pillar: Vector3 in _pillar_positions:
			if Vector2(at.x - pillar.x, at.z - pillar.z).length() < TARGET_CLEAR:
				clear = false
				break
		if clear:
			break
	return at


func _solid(shape: Shape3D, mesh: Mesh) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	if mesh != null:
		var view: MeshInstance3D = MeshInstance3D.new()
		view.mesh = mesh
		body.add_child(view)
	return body
