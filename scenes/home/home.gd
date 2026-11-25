class_name Home
extends DualScene
## Launcher. Bottom: one big card per ExampleEntry in data/examples/ (icon, title, tagline, category), opened by touch
## or gamepad (up / down wraps around, A opens). Top: the focused example in detail, the controls and the device.
## Both screens are ON_CHANGE: nothing redraws while you read.

const EXAMPLES_DIR: String = "res://data/examples"
const CARD_HEIGHT: float = 44.0
const CATEGORY_COLORS: Dictionary[ExampleEntry.Category, Color] = {
	ExampleEntry.Category.BASICS: Color(0.553, 0.765, 0.988),
	ExampleEntry.Category.INPUT: Color(0.565, 0.878, 0.584),
	ExampleEntry.Category.PHYSICS: Color(0.976, 0.659, 0.427),
	ExampleEntry.Category.RENDER: Color(0.788, 0.580, 0.957),
	ExampleEntry.Category.STRESS: Color(0.957, 0.447, 0.447),
	ExampleEntry.Category.SETTINGS: Color(0.690, 0.702, 0.765),
	ExampleEntry.Category.SHOWCASE: Color(1.0, 0.851, 0.333),
}
const MUTED: Color = Color(0.541, 0.561, 0.639)

var _entries: Array[ExampleEntry] = []

@onready var _list: VBoxContainer = %List
@onready var _category: Label = %Category
@onready var _icon: TextureRect = %Icon
@onready var _title: Label = %Title
@onready var _tagline: Label = %Tagline
@onready var _description: Label = %Description
@onready var _device: Label = %Device


func _ready() -> void:
	super._ready()
	for file: String in ResourceLoader.list_directory(EXAMPLES_DIR):
		if file.ends_with(".tres"):
			_entries.append(load(EXAMPLES_DIR.path_join(file)) as ExampleEntry)
	_entries.sort_custom(func(a: ExampleEntry, b: ExampleEntry) -> bool: return a.order < b.order)
	for entry: ExampleEntry in _entries:
		var card: Button = _make_card(entry)
		card.focus_entered.connect(_show_entry.bind(entry))
		card.pressed.connect(Screens.change_scene.bind(entry.scene))
		_list.add_child(card)
	_wrap_focus()
	_device.text = tr("HOME_DEVICE") % [
		Screens.profile.display_name, Screens.profile.gap_mm, ScreensService.Mode.keys()[Screens.mode],
	]
	if _list.get_child_count() > 0:
		(_list.get_child(0) as Button).grab_focus()


## A tall button: 2x icon, title over a muted tagline, category tag on the right. Children ignore the mouse so the
## whole card is one touch target.
func _make_card(entry: ExampleEntry) -> Button:
	var card: Button = Button.new()
	card.name = entry.resource_path.get_file().get_basename()
	card.custom_minimum_size = Vector2(0.0, CARD_HEIGHT)
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6.0
	row.offset_right = -6.0
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	var icon: TextureRect = TextureRect.new()
	icon.texture = entry.icon
	icon.custom_minimum_size = Vector2(32.0, 32.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var text: VBoxContainer = VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 0)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var title: Label = Label.new()
	title.text = entry.title_key
	text.add_child(title)
	var tagline: Label = Label.new()
	tagline.text = entry.tagline_key
	tagline.add_theme_color_override("font_color", MUTED)
	tagline.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(tagline)

	var tag: Label = Label.new()
	tag.text = "CAT_" + ExampleEntry.Category.keys()[entry.category]
	tag.add_theme_color_override("font_color", CATEGORY_COLORS[entry.category])
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tag)
	return card


## Up from the first card goes to the last one and down from the last to the first.
func _wrap_focus() -> void:
	var count: int = _list.get_child_count()
	if count < 2:
		return
	var first: Button = _list.get_child(0) as Button
	var last: Button = _list.get_child(count - 1) as Button
	first.focus_neighbor_top = first.get_path_to(last)
	last.focus_neighbor_bottom = last.get_path_to(first)


func _show_entry(entry: ExampleEntry) -> void:
	_category.text = "CAT_" + ExampleEntry.Category.keys()[entry.category]
	_category.add_theme_color_override("font_color", CATEGORY_COLORS[entry.category])
	_icon.texture = entry.icon
	_title.text = entry.title_key
	_tagline.text = entry.tagline_key
	_description.text = entry.description_key
	request_redraw(Screen.TOP)
	request_redraw(Screen.BOTTOM)
