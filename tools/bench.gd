class_name PerfBench
extends SceneTree
## Headless benchmark of every launcher example:
##   $GODOT_PATH --headless --fixed-fps 60 --path . --script res://tools/bench.gd [-- --ticks=600] [--only=<name part>]
## `--fixed-fps 60` runs one physics step per frame as fast as the CPU allows, so a frame's wall time is the whole
## CPU cost of that frame. Each example opens, warms up, gets one `ui_accept` press (rolls the dice, fires in hunter),
## then runs for `ticks` physics steps. Prints one Markdown table row per example. Median and 95th percentile, not
## mean: other programs on the machine add spikes.
##
## Headless means the dummy renderer: no GPU work, no draw calls. What it measures is the CPU side (scripts,
## physics, scene tree) and the size of what the GPU would get: visible meshes, canvas items, shadow casting lights,
## and viewports that redraw every frame. See docs/PERFORMANCE.md.

const EXAMPLES_DIR: String = "res://data/examples"
const WARMUP_FRAMES: int = 30
const DEFAULT_TICKS: int = 600

var _started: bool = false
var _physics_ticks: int = 0
var _physics_at: int = 0


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	var ticks: int = DEFAULT_TICKS
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--ticks="):
			ticks = arg.trim_prefix("--ticks=").to_int()
		elif arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	physics_frame.connect(_on_physics_frame)
	var paths: PackedStringArray = []
	for file: String in ResourceLoader.list_directory(EXAMPLES_DIR):
		if file.ends_with(".tres"):
			var entry: ExampleEntry = load(EXAMPLES_DIR.path_join(file)) as ExampleEntry
			if only == "" or entry.scene.contains(only):
				paths.append(entry.scene)
	paths.sort()
	print("Godot %s, %d physics ticks per example, headless (CPU only)\n" % [Engine.get_version_info()["string"], ticks])
	print("| Example | frame µs (median) | frame µs (p95) | physics µs (median) | nodes | new objects/frame | meshes | canvas items | shadow lights | ALWAYS viewports | _process nodes |")
	print("|---|---|---|---|---|---|---|---|---|---|---|")
	for path: String in paths:
		await _bench(path, ticks)
	quit(0)


func _bench(path: String, ticks: int) -> void:
	var scene: Node = (load(path) as PackedScene).instantiate()
	root.add_child(scene)
	for i: int in WARMUP_FRAMES:
		await process_frame
	var press: InputEventAction = InputEventAction.new()
	press.action = &"ui_accept"
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	var release: InputEventAction = InputEventAction.new()
	release.action = &"ui_accept"
	Input.parse_input_event(release)
	await process_frame

	var objects_before: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_physics_ticks = 0
	var frame_usec: PackedFloat64Array = []
	var physics_usec: PackedFloat64Array = []
	var last: int = Time.get_ticks_usec()
	while _physics_ticks < ticks:
		await process_frame
		var now: int = Time.get_ticks_usec()
		frame_usec.append(float(now - last))
		# physics_frame is emitted before _physics_process and the physics server step, process_frame after them.
		physics_usec.append(float(now - _physics_at))
		last = now
	var objects_after: int = int(Performance.get_monitor(Performance.OBJECT_COUNT))

	var counts: Dictionary[String, int] = {"meshes": 0, "canvas": 0, "shadows": 0, "always": 0, "process": 0}
	_count(scene, counts)
	frame_usec.sort()
	physics_usec.sort()
	print("| %s | %.0f | %.0f | %.0f | %d | %.2f | %d | %d | %d | %d | %d |" % [
		path.get_file().get_basename(),
		_percentile(frame_usec, 0.5),
		_percentile(frame_usec, 0.95),
		_percentile(physics_usec, 0.5),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		float(objects_after - objects_before) / frame_usec.size(),
		counts["meshes"], counts["canvas"], counts["shadows"], counts["always"], counts["process"],
	])
	scene.queue_free()
	await process_frame
	await process_frame


func _on_physics_frame() -> void:
	_physics_ticks += 1
	_physics_at = Time.get_ticks_usec()


## `sorted` must be sorted ascending.
func _percentile(sorted: PackedFloat64Array, at: float) -> float:
	if sorted.is_empty():
		return 0.0
	return sorted[mini(int(sorted.size() * at), sorted.size() - 1)]


## Walks the scene: what the renderer would draw, and which nodes run every frame.
func _count(node: Node, counts: Dictionary[String, int]) -> void:
	if node is GeometryInstance3D and (node as GeometryInstance3D).is_visible_in_tree():
		counts["meshes"] += 1
	elif node is CanvasItem and (node as CanvasItem).is_visible_in_tree():
		counts["canvas"] += 1
	if node is Light3D and (node as Light3D).shadow_enabled and (node as Light3D).is_visible_in_tree():
		counts["shadows"] += 1
	if node is SubViewport and (node as SubViewport).render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		counts["always"] += 1
	if node.is_processing() or node.is_physics_processing():
		counts["process"] += 1
	for child: Node in node.get_children():
		_count(child, counts)
