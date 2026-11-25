class_name ExampleEntry
extends Resource
## One entry of the launcher (scenes/home). Like Bevy's examples list: a scene, a category, what it shows.

enum Category { BASICS, INPUT, PHYSICS, RENDER, STRESS, SETTINGS, SHOWCASE }

@export var title_key: String = ""
## One short line under the title in the launcher list.
@export var tagline_key: String = ""
## The long text on the top screen when the entry has focus.
@export var description_key: String = ""
@export var category: Category = Category.BASICS
## 16x16 pixel icon, drawn at 2x in the list and 4x on the top screen.
@export var icon: Texture2D
@export_file("*.tscn") var scene: String = ""
## Sort order inside the launcher (low first).
@export var order: int = 0
