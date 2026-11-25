class_name TestExamples
extends TestCase
## Smoke test: every launcher entry opens, runs a few frames and attaches to Screens without errors.


func test_every_example_opens() -> void:
	var dir: String = "res://data/examples"
	for file: String in ResourceLoader.list_directory(dir):
		if not file.ends_with(".tres"):
			continue
		var entry: ExampleEntry = load(dir.path_join(file)) as ExampleEntry
		ok(ResourceLoader.exists(entry.scene), "%s: scene exists" % file)
		var scene: DualScene = add_scene(load(entry.scene)) as DualScene
		await frames(5)
		eq(Screens.current, scene, "%s attached" % file)
		cleanup()
		await frames(1)


func test_home_lists_every_example() -> void:
	var home: Home = add_scene(load("res://scenes/home/home.tscn")) as Home
	await frames(2)
	var count: int = 0
	for file: String in ResourceLoader.list_directory("res://data/examples"):
		if file.ends_with(".tres"):
			count += 1
	eq(home.get_node("%List").get_child_count(), count, "one card per entry")
	var first: Button = home.get_node("%List").get_child(0) as Button
	ok(first.has_focus(), "first card has focus for the gamepad")
	ok(first.focus_neighbor_top != NodePath(), "up from the first card wraps to the last")


func test_every_entry_has_icon_and_tagline() -> void:
	for file: String in ResourceLoader.list_directory("res://data/examples"):
		if not file.ends_with(".tres"):
			continue
		var entry: ExampleEntry = load("res://data/examples".path_join(file)) as ExampleEntry
		ok(entry.icon != null, "%s: icon" % file)
		ok(entry.tagline_key != "" and tr(entry.tagline_key) != entry.tagline_key, "%s: translated tagline" % file)


## Every example of this repo (not the addon's settings) has the shared hint strip on both screens and a Home button.
func test_every_example_has_hints_and_home() -> void:
	for file: String in ResourceLoader.list_directory("res://data/examples"):
		var entry: ExampleEntry = load("res://data/examples".path_join(file)) as ExampleEntry
		if not entry.scene.begins_with("res://examples/"):
			continue
		var scene: DualScene = add_scene(load(entry.scene)) as DualScene
		await frames(1)
		var top: ExampleHud = scene.top_viewport.get_node_or_null("TopHud") as ExampleHud
		var bottom: ExampleHud = scene.bottom_viewport.get_node_or_null("BottomHud") as ExampleHud
		ok(top != null and tr(top.hint_key) != top.hint_key, "%s: translated top hint" % file)
		ok(bottom != null and bottom.show_home, "%s: Home button on the bottom screen" % file)
		cleanup()
		await frames(1)
