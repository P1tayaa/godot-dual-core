class_name ExampleHud
extends CanvasLayer
## Shared overlay of every example, one per screen: a hint strip on one edge of the screen. On the bottom screen it
## carries a Home button (same as H / Start), on the top screen a reminder of that key. A CanvasLayer is drawn only
## by its own viewport, so it sits above 2D, 3D and physical-world content alike. Only the button takes touches.

enum Edge { TOP, BOTTOM }

const HEIGHT: float = 22.0

## Translation key of what to do on this screen.
@export var hint_key: String = ""
@export var edge: Edge = Edge.TOP
## True on the bottom (touch) screen: shows the Home button instead of the key reminder.
@export var show_home: bool = false

@onready var _strip: PanelContainer = %Strip
@onready var _hint: Label = %Hint
@onready var _home: Button = %Home
@onready var _keys: Label = %Keys


func _ready() -> void:
	_hint.text = hint_key
	_home.visible = show_home
	_keys.visible = not show_home
	_home.pressed.connect(Screens.go_home, CONNECT_DEFERRED)
	if edge == Edge.BOTTOM:
		_strip.anchor_top = 1.0
		_strip.offset_top = -HEIGHT
		_strip.offset_bottom = 0.0
	else:
		_strip.anchor_bottom = 0.0
		_strip.offset_top = 0.0
		_strip.offset_bottom = HEIGHT
