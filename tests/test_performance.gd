class_name TestPerformance
extends TestCase
## Performance rules from docs/PERFORMANCE.md, checked headless. Timings live in tools/bench.gd (they depend on the
## machine); these tests only check what does not: allocations, redraw modes, draw call shape, shadow settings.

const EXAMPLES_DIR: String = "res://data/examples"


func _example_scenes() -> PackedStringArray:
	var paths: PackedStringArray = []
	for file: String in ResourceLoader.list_directory(EXAMPLES_DIR):
		if file.ends_with(".tres"):
			paths.append((load(EXAMPLES_DIR.path_join(file)) as ExampleEntry).scene)
	return paths


## No example keeps creating objects (nodes, resources) frame after frame once it runs. Some Controls create a few
## objects lazily (theme cache, focus) at some point: only growth in every one of three windows counts as a leak.
func test_no_example_allocates_objects_every_frame() -> void:
	for path: String in _example_scenes():
		add_scene(load(path))
		await frames(20)
		var growing_windows: int = 0
		for window: int in 3:
			var before: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
			await frames(20)
			if int(Performance.get_monitor(Performance.OBJECT_COUNT)) > before:
				growing_windows += 1
		ok(growing_windows < 3, "%s: object count grows every frame window" % path.get_file())
		cleanup()
		await frames(2)


## A directional light with shadows uses one orthogonal pass and a range that fits the scene.
func test_shadows_are_one_short_pass() -> void:
	for path: String in _example_scenes():
		var scene: Node = add_scene(load(path))
		await frames(1)
		for light: Node in scene.find_children("*", "DirectionalLight3D", true, false):
			var sun: DirectionalLight3D = light as DirectionalLight3D
			if not sun.shadow_enabled:
				continue
			eq(sun.directional_shadow_mode, DirectionalLight3D.SHADOW_ORTHOGONAL, "%s: orthogonal shadow" % path.get_file())
			ok(sun.directional_shadow_max_distance <= 60.0, "%s: shadow range %.0f" % [
				path.get_file(), sun.directional_shadow_max_distance])
		cleanup()
		await frames(2)


func test_hunter_pillars_are_one_draw() -> void:
	var hunter: Hunter = add_scene(load("res://examples/hunter/hunter.tscn")) as Hunter
	await frames(2)
	var multimeshes: Array[Node] = hunter.find_children("*", "MultiMeshInstance3D", true, false)
	eq(multimeshes.size(), 1, "one MultiMesh")
	eq((multimeshes[0] as MultiMeshInstance3D).multimesh.instance_count, Hunter.PILLAR_COUNT, "every pillar in it")


## Standing still, the radar is not redrawn: the bottom screen (ON_CHANGE) costs nothing.
func test_hunter_radar_idle_does_not_redraw() -> void:
	var hunter: Hunter = add_scene(load("res://examples/hunter/hunter.tscn")) as Hunter
	await frames(5)
	eq(hunter.bottom_redraw, DualScene.Redraw.ON_CHANGE, "bottom is ON_CHANGE")
	var redraws: Array[int] = [0]
	hunter._radar.draw.connect(func() -> void: redraws[0] += 1)
	await frames(10)
	eq(redraws[0], 0, "idle radar not redrawn")
	hunter._turn(0.1, 0.0)
	await frames(2)
	eq(redraws[0], 1, "turning redraws once")


## The ball at rest sleeps; both screens then stop redrawing until it wakes.
func test_throw_gap_rest_stops_redraw() -> void:
	var scene: ThrowGap = add_scene(load("res://examples/throw_gap/throw_gap.tscn")) as ThrowGap
	var asleep: bool = false
	for i: int in 400:
		await physics_frames(1)
		if scene._ball.sleeping:
			asleep = true
			break
	ok(asleep, "ball falls asleep at rest")
	await frames(1)
	eq(scene.top_redraw, DualScene.Redraw.ON_CHANGE, "top ON_CHANGE at rest")
	eq(scene.bottom_redraw, DualScene.Redraw.ON_CHANGE, "bottom ON_CHANGE at rest")
	scene._reset_ball()
	await physics_frames(2)
	eq(scene.top_redraw, DualScene.Redraw.ALWAYS, "top ALWAYS once the ball moves")


func test_scene_3d_stops_processing_without_spin() -> void:
	var scene: Scene3D = add_scene(load("res://examples/scene_3d/scene_3d.tscn")) as Scene3D
	await frames(2)
	ok(scene.is_processing(), "spinning processes")
	scene._spin_button.pressed.emit()
	ok(not scene.is_processing(), "spin off: no _process")
