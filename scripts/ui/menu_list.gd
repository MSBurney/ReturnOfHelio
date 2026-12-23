class_name MenuList
extends Control

## Vertical menu used by every screen. Works with keyboard, gamepad, mouse and touch.
##
## Items are dictionaries:
##   {"label", "act": Callable}                         button
##   {"label", "get": Callable, "set": Callable}        on/off toggle
##   {"label", "get", "set", "min", "max"}              slider
##   {"label", "get", "set", "options": [...]}          choice
##   {"label", "value": Callable, "act": Callable}      button with a value on the right
## Optional keys: "off" (disabled), "note" (help line)

signal cancelled

const ROW := 13

var items: Array = []
var index := 0
var top := 0
var rows := 12
var active := true
var framed := true
var style := 0
var title := ""
var _t := 0.0
var _stick := StickSteps.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stick.hold(StickSteps.pad())

func setup(list: Array, width: float, at: Vector2, heading: String = "", visible_rows: int = 12) -> MenuList:
	items = list
	title = heading
	rows = mini(visible_rows, items.size())
	size = Vector2(width, rows * ROW + 16 + (14 if title != "" else 0))
	position = (at - Vector2(size.x * 0.5, 0)).round()
	index = 0
	top = 0
	if not _ok(0):
		_step(1)
	return self

## Highlight an item by its label, so coming back to a menu keeps your place.
func select(label: String) -> void:
	for i in items.size():
		if items[i].get("label", "") == label and _ok(i):
			index = i
			top = clampi(top, maxi(i - rows + 1, 0), i)

func _ok(i: int) -> bool:
	return i >= 0 and i < items.size() and not items[i].get("off", false) and not items[i].has("heading")

func _step(d: int) -> void:
	for n in items.size():
		index = posmod(index + d, items.size())
		if _ok(index):
			break
	top = clampi(top, maxi(index - rows + 1, 0), index)
	if index <= 1:
		top = 0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not _listening():
		_stick.hold(StickSteps.pad())
		return
	var d := _stick.step(StickSteps.pad(), delta)
	if d.y != 0:
		_step(d.y)
		AudioManager.play_sfx("ui_move")
	elif d.x != 0:
		_adjust(d.x)

func _listening() -> bool:
	return active and not is_queued_for_deletion() and is_visible_in_tree() and not items.is_empty() and not TransitionManager.busy()

func _input(event: InputEvent) -> void:
	if not _listening() or event is InputEventJoypadMotion:       # the stick is read in _process
		return
	if event is InputEventMouse:
		_mouse(event)
		return
	var used := true
	if event.is_action_pressed("ui_up", true):
		_step(-1)
		AudioManager.play_sfx("ui_move")
	elif event.is_action_pressed("ui_down", true):
		_step(1)
		AudioManager.play_sfx("ui_move")
	elif event.is_action_pressed("ui_left", true):
		_adjust(-1)
	elif event.is_action_pressed("ui_right", true):
		_adjust(1)
	elif event.is_action_pressed("ui_accept"):
		choose()
	elif event.is_action_pressed("ui_cancel"):
		AudioManager.play_sfx("ui_cancel")
		cancelled.emit()
	else:
		used = false
	if used and is_inside_tree():
		get_viewport().set_input_as_handled()

func _row_at(p: Vector2) -> int:
	var y := p.y - 8 - (14 if title != "" else 0)
	if p.x < 0 or p.x > size.x or y < 0 or y >= rows * ROW:
		return -1
	return top + int(y / ROW)

func _mouse(event: InputEvent) -> void:
	var p := get_global_transform_with_canvas().affine_inverse() * (event as InputEventMouse).position
	var r := _row_at(p)
	if event is InputEventMouseMotion:
		if _ok(r) and r != index:
			index = r
			AudioManager.play_sfx("ui_move")
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			top = clampi(top + 1, 0, maxi(items.size() - rows, 0))
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			top = clampi(top - 1, 0, maxi(items.size() - rows, 0))
		elif event.button_index == MOUSE_BUTTON_LEFT and _ok(r):
			index = r
			get_viewport().set_input_as_handled()
			if items[r].has("get") and not (items[r]["get"] as Callable).call() is bool:
				_adjust(1 if p.x > size.x * 0.72 else -1)
			else:
				choose()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			cancelled.emit()

func choose() -> void:
	var it: Dictionary = items[index]
	if not _ok(index):
		AudioManager.play_sfx("ui_error")
	elif it.has("get"):
		_adjust(1)
	elif it.has("act"):
		AudioManager.play_sfx("ui_accept")
		(it["act"] as Callable).call()

func _adjust(d: int) -> void:
	var it: Dictionary = items[index]
	if not it.has("get") or not _ok(index):
		return
	var v: Variant = (it["get"] as Callable).call()
	if v is bool:
		v = not v
	elif it.has("options"):
		var o: Array = it["options"]
		v = o[posmod(o.find(v) + d, o.size())]
	else:
		v = clampi(int(v) + d, it["min"], it["max"])
	(it["set"] as Callable).call(v)
	AudioManager.play_sfx("ui_move")

func _draw() -> void:
	if framed:
		UI.window(self, Rect2(Vector2.ZERO, size), style)
	var y := 8.0
	if title != "":
		UI.center(self, title, Vector2(size.x * 0.5, y), UI.GOLD)
		y += 14
	for i in range(top, mini(top + rows, items.size())):
		var it: Dictionary = items[i]
		var on := i == index and active
		var c := UI.WHITE if on else UI.SKY
		if it.has("heading"):
			UI.text(self, it["heading"], Vector2(10, y + 2), UI.GOLD)
			y += ROW
			continue
		if it.get("off", false):
			c = UI.DIM
		var label := str(it["label"])
		var has_value := it.has("get") or it.has("value")
		if on:
			draw_rect(Rect2(6, y, size.x - 12, ROW - 1), Color("0058f8") if style == 0 else Color("404040"))
			Sprites.draw_icon(self, GameState.hero + "_default_head_1", Rect2(8 + absf(sin(_t * 6.0)) * 2.0, y - 2, 16, 16))
		if has_value or it.get("left", false):
			UI.text(self, label, Vector2(27, y + 2), c)
		else:
			UI.center(self, label, Vector2(size.x * 0.5 + 4, y + 2), c)
		if has_value:
			var v: Variant = (it["get"] as Callable).call() if it.has("get") else (it["value"] as Callable).call()
			if v is bool:
				UI.right(self, "ON" if v else "OFF", Vector2(size.x - 12, y + 2), UI.GREEN if v else UI.DIM)
			elif it.has("max") and it["max"] <= 10 and it["min"] == 0:
				for k in int(it["max"]):
					draw_rect(Rect2(size.x - 13 - (int(it["max"]) - k) * 6, y + 3, 4, 6), (UI.GOLD if k < int(v) else Color("404040")))
			else:
				UI.right(self, ("← %s →" if it.has("get") else "%s") % str(v).to_upper(), Vector2(size.x - 12, y + 2), UI.GOLD if on else c)
		y += ROW
	if top > 0:
		UI.text(self, "↑", Vector2(size.x - 14, 4), UI.GOLD)
	if top + rows < items.size():
		UI.text(self, "↓", Vector2(size.x - 14, size.y - 13), UI.GOLD)
