class_name Overlay
extends Control

## Base for full-screen panels: dims the game and keeps animating while paused.

var clock := 0.0
var dim := 0.65

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	size = UI.SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	build()

func build() -> void:
	pass

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func shade() -> void:
	# Checkerboard dither instead of smooth alpha, to stay in period.
	draw_rect(Rect2(Vector2.ZERO, UI.SCREEN), Color(0, 0, 0, dim))

func menu(items: Array, width: float, at: Vector2, title: String = "", rows: int = 12) -> MenuList:
	var m := MenuList.new()
	m.setup(items, width, at, title, rows)
	add_child(m)
	return m
