class_name EditorUI
extends Control

## Toolbar, palette and pop-up menus of the level editor.

const TOOLS: Array = [["draw", "Draw"], ["erase", "Erase (or right mouse)"], ["fill", "Fill area"], ["rect", "Rectangle"], ["up", "Raise ground"], ["down", "Lower ground"], ["move", "Select / drag view"], ["pick", "Copy tile or object"]]
const TABS: Array[String] = ["Ground", "Basics", "Items", "Enemies", "Gimmicks", "Hazards", "Scenery"]
const SHOWN := 12
const TERRAIN_ICON := {"Ground": 0, "Path": 6, "Ice": 8, "Mud": 12, "Crumbling Floor": 10, "Spikes": 14, "Water": 32, "Lava": 36, "Conveyor": 48, "Dash Pad": 100, "Ramp": 64, "Rail": 86}

var ed: LevelEditor
var pointer := Vector2(213, 120)     ## last mouse or touch position
var menu: MenuList = null
var _buttons: Array = []         ## [Rect2, tooltip, Callable]
var _tip := ""
var _note := ""
var _note_t := 0.0
var _scroll := 0
var _edit: LineEdit = null
var _help := false

func _ready() -> void:
	size = UI.SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_note_t = maxf(_note_t - delta, 0.0)

func toast(s: String) -> void:
	_note = s
	_note_t = 4.0

func typing() -> bool:
	return _edit != null

func mouse_over() -> bool:
	var p := pointer
	return p.y < 20 or p.y > 194 or (p.x < 20 and p.y < 182) or (menu != null and Rect2(menu.position, menu.size).has_point(p)) or _help

# ------------------------------------------------------------------ input
func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouse):
		if visible and _help and event is InputEventKey and event.pressed:
			_help = false
			get_viewport().set_input_as_handled()
		return
	var p: Vector2 = (event as InputEventMouse).position
	pointer = p
	if menu and Rect2(menu.position, menu.size).has_point(p):
		return                       # the menu handles its own clicks
	_tip = ""
	for b: Array in _buttons:
		if (b[0] as Rect2).has_point(p):
			_tip = b[1]
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				get_viewport().set_input_as_handled()
				if typing():
					_finish_text(false)
				(b[2] as Callable).call()
				return
	if event is InputEventMouseButton and event.pressed:
		if _help:
			_help = false
			get_viewport().set_input_as_handled()
			return
		if p.y > 194:
			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: _scroll += 1
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP: _scroll -= 1
		if mouse_over():
			get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ drawing
func _btn(r: Rect2, icon: String, tip: String, act: Callable, on: bool = false, enabled: bool = true) -> void:
	draw_rect(r, UI.GOLD if on else Color("0000bc"))
	draw_rect(r.grow(-1), Color("0058f8") if on or _tip == tip else Color("000050"))
	UI.icon(self, icon, r.position + (r.size - Vector2(16, 16)) * 0.5, Color.WHITE if enabled else Color(1, 1, 1, 0.3))
	_buttons.append([r, tip, act])

func _label_btn(r: Rect2, text: String, tip: String, act: Callable, on: bool = false, color: Color = UI.WHITE) -> void:
	draw_rect(r, UI.GOLD if on else Color("0000bc"))
	draw_rect(r.grow(-1), Color("0058f8") if on or _tip == tip else Color("000050"))
	UI.center(self, text, r.position + Vector2(r.size.x * 0.5, r.size.y * 0.5 - 4), color)
	_buttons.append([r, tip, act])

func _draw() -> void:
	_buttons.clear()
	if ed.room == null:
		return
	# --- top bar
	draw_rect(Rect2(0, 0, 426, 19), Color.BLACK)
	_btn(Rect2(1, 1, 18, 17), "menu", "Menu (Esc)", main_menu)
	_btn(Rect2(20, 1, 18, 17), "save", "Save (Ctrl+S)", ed.save)
	_btn(Rect2(39, 1, 18, 17), "undo", "Undo (Ctrl+Z)", ed.undo, false, ed.can_undo())
	_btn(Rect2(58, 1, 18, 17), "redo", "Redo (Ctrl+Y)", ed.redo, false, ed.can_redo())
	_label_btn(Rect2(86, 1, 14, 17), "←", "Previous room", ed.step_room.bind(-1))
	var n := ed.data.rooms.find(ed.room) + 1
	_label_btn(Rect2(101, 1, 142, 17), "%s %d/%d" % [(ed.room.title if ed.room.title != "" else ed.room.id).left(12), n, ed.data.rooms.size()], "Room settings", room_menu)
	_label_btn(Rect2(244, 1, 14, 17), "→", "Next room", ed.step_room.bind(1))
	_btn(Rect2(259, 1, 18, 17), "room", "Add a room", ed.add_room)
	_btn(Rect2(288, 1, 18, 17), "grid", "Show empty cells (G)", ed.toggle_grid, ed.terrain.show_empty)
	_btn(Rect2(307, 1, 18, 17), "help", "Help (F1)", help_menu)
	_label_btn(Rect2(360, 1, 65, 17), "▶ PLAY", "Test from the start (F5). F6 tests from the cursor.", ed.play, false, UI.GREEN)
	# --- tools
	for i in TOOLS.size():
		_btn(Rect2(1, 21 + i * 18, 18, 17), TOOLS[i][0], "%s (%d)" % [TOOLS[i][1], i + 1], ed.set_tool.bind(i), ed.tool == i)
	_label_btn(Rect2(1, 166, 18, 13), "×%d" % ed.size, "Brush size (B)", func() -> void: ed.size = ed.size % 4 + 1)
	_label_btn(Rect2(1, 180, 18, 13), "H%d" % ed.brush_h, "Height for new ground (Q / E)", func() -> void: ed.brush_h = (ed.brush_h + 1) % 8)
	# --- palette
	draw_rect(Rect2(0, 194, 426, 46), Color.BLACK)
	var x := 1.0
	for t in TABS:
		var w := UI.width(t) + 9
		_label_btn(Rect2(x, 195, w, 11), t, t, _set_tab.bind(t), ed.category == t)
		x += w + 1
	var items := _palette()
	_scroll = clampi(_scroll, 0, maxi(items.size() - SHOWN, 0))
	for i in range(_scroll, mini(_scroll + SHOWN, items.size())):
		var r := Rect2(9 + (i - _scroll) * 34, 207, 33, 32)
		var k: String = items[i]
		var on := ed.brush == k
		draw_rect(r, UI.GOLD if on else Color("0000bc"))
		draw_rect(r.grow(-1), Color("0058f8") if on else Color("000050"))
		if ed.category == "Ground":
			_tile_icon(k, r)
		else:
			Sprites.draw_icon(self, str(ObjectDB.info(k)["icon"]), r.grow(-3))
		_buttons.append([r, k if ed.category == "Ground" else str(ObjectDB.info(k)["name"]), _set_brush.bind(k)])
	if _scroll > 0:
		_label_btn(Rect2(0, 207, 8, 32), "←", "More", func() -> void: _scroll -= 4)
	if _scroll + SHOWN < items.size():
		_label_btn(Rect2(418, 207, 8, 32), "→", "More", func() -> void: _scroll += 4)
	# --- status line
	var line := _note if _note_t > 0.0 else _tip
	if line == "":
		line = (ed.brush if ed.category == "Ground" else str(ObjectDB.info(ed.brush).get("name", "")))
		if _turns():
			line += "  %s (R turns)" % Tiles.DIR_NAMES[ed.turn]
	UI.text(self, line, Vector2(24, 183), UI.GOLD if _note_t > 0.0 else UI.WHITE)
	if ed.room.inside(ed.hover.x, ed.hover.y) and _note_t <= 0.0:
		UI.right(self, "%d,%d  H%d" % [ed.hover.x, ed.hover.y, ed.room.height(ed.hover.x, ed.hover.y)], Vector2(422, 183), UI.SKY)
	if ed.dirty:
		draw_rect(Rect2(33, 3, 3, 3), UI.PINK)
	if _help:
		_draw_help()

func _turns() -> bool:
	if ed.category == "Ground":
		return ed.brush in ["Ramp", "Conveyor", "Dash Pad"]
	return ObjectDB.defaults(ed.brush).has("face")

func _palette() -> Array:
	if ed.category == "Ground":
		return LevelEditor.GROUND.map(func(g: Array) -> String: return g[0])
	return ObjectDB.in_category(ed.category)

func _tile_icon(k: String, r: Rect2) -> void:
	var slot: int = TERRAIN_ICON[k]
	match k:
		"Conveyor": slot += ed.turn * 4
		"Dash Pad": slot += ed.turn
		"Ramp": slot += ed.turn * 4 + 2
	var tex := ed.terrain._tex
	var at := r.position + Vector2(0, -7)
	draw_texture_rect_region(tex, Rect2(at, Vector2(32, 32)), Rect2((slot % 16) * 32, (slot / 16) * 32, 32, 32))
	if k == "Rail":
		draw_texture_rect_region(tex, Rect2(at, Vector2(32, 32)), Rect2(0, 0, 32, 32))
		draw_texture_rect_region(tex, Rect2(at, Vector2(32, 32)), Rect2((slot % 16) * 32, (slot / 16) * 32, 32, 32))

func _set_tab(t: String) -> void:
	ed.category = t
	_scroll = 0
	ed.brush = _palette()[0]
	ed.tool = LevelEditor.Tool.DRAW if t != "Ground" or ed.tool in [LevelEditor.Tool.SELECT, LevelEditor.Tool.PICK] else ed.tool
	AudioManager.play_sfx("ui_move")

func _set_brush(k: String) -> void:
	ed.brush = k
	if ed.tool not in [LevelEditor.Tool.DRAW, LevelEditor.Tool.FILL, LevelEditor.Tool.RECT] or (ed.category != "Ground" and ed.tool == LevelEditor.Tool.FILL):
		ed.tool = LevelEditor.Tool.DRAW
	AudioManager.play_sfx("ui_move")

# ------------------------------------------------------------------ menus
func close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
	if typing():
		_finish_text(false)
	ed.selected = {}

func _show(items: Array, width: float, at: Vector2, title: String, rows: int = 12) -> void:
	if menu:
		menu.queue_free()
	menu = MenuList.new()
	menu.setup(items, width, at, title, rows)
	menu.cancelled.connect(close_menu)
	add_child(menu)

func main_menu() -> void:
	close_menu()
	_show([
		{"label": "Continue", "act": close_menu},
		{"label": "Level Settings", "act": level_menu},
		{"label": "Check for Problems", "act": check_menu},
		{"label": "New Level", "act": _guard.bind(func() -> void:
			close_menu()
			ed.open(LevelData.blank()))},
		{"label": "Open...", "act": _guard.bind(open_menu)},
		{"label": "Copy Share Code", "act": func() -> void:
			DisplayServer.clipboard_set(ed.data.to_code())
			close_menu()
			toast("Share code copied to the clipboard.")},
		{"label": "Exit Editor", "act": _guard.bind(func() -> void: GameState.go(GameState.TITLE))},
	], 190, Vector2(213, 40), "LEVEL EDITOR")

func _guard(then: Callable) -> void:
	if not ed.dirty:
		then.call()
		return
	_show([
		{"label": "Save First", "act": func() -> void:
			if ed.save():
				then.call()},
		{"label": "Don't Save", "act": then},
		{"label": "Cancel", "act": close_menu},
	], 180, Vector2(213, 70), "Unsaved changes!")

func open_menu() -> void:
	var items: Array = []
	for p in TitleScreen.user_levels():
		var l := LevelData.load_file(p)
		if l:
			items.append({"label": l.title, "left": true, "act": _open.bind(l)})
	items.append({"heading": "GAME LEVELS" if ed.can_edit_project_files() else "LEARN FROM (OPENS A COPY)"})
	for e: Dictionary in GameState.campaign:
		items.append({"label": e["title"], "left": true, "act": func() -> void:
			var l := LevelData.load_file(e["file"])
			if l:
				_open(l)})
	if FileAccess.file_exists("user://editor_draft.json"):
		items.append({"label": "Last Playtest Draft", "left": true, "act": func() -> void:
			var l := LevelData.load_file("user://editor_draft.json")
			if l:
				l.path = ""
				_open(l)})
	items.append({"label": "Back", "act": main_menu})
	_show(items, 250, Vector2(213, 26), "OPEN", 11)

func _open(l: LevelData) -> void:
	close_menu()
	ed.open(l)

func check_menu() -> void:
	var list := ed.data.problems()
	if list.is_empty():
		close_menu()
		toast("Looks good! No problems found.")
		return
	var items: Array = []
	for s in list:
		for line in UI.wrap(s, 330):
			items.append({"heading": line})
	items.append({"label": "OK", "act": close_menu})
	_show(items, 356, Vector2(213, 40), "PROBLEMS", 11)

func help_menu() -> void:
	close_menu()
	_help = true

func _pick_names(ids: Array, empty: String) -> Array:
	return ids.map(func(s: String) -> String: return s if s != "" else empty)

func level_menu() -> void:
	_show([
		{"label": "Title", "value": func() -> String: return ed.data.title.left(16), "act": _text.bind("LEVEL TITLE", ed.data.title, func(s: String) -> void:
			ed.snapshot()
			ed.data.title = s, level_menu)},
		{"label": "Author", "value": func() -> String: return ed.data.author.left(14), "act": _text.bind("AUTHOR", ed.data.author, func(s: String) -> void:
			ed.snapshot()
			ed.data.author = s, level_menu)},
		{"label": "Look", "get": func() -> String: return ed.data.theme, "set": func(v: String) -> void:
			ed.snapshot()
			ed.data.theme = v
			ed.refresh(), "options": Themes.names()},
		{"label": "Music", "get": func() -> String: return ed.data.music if ed.data.music != "" else "auto", "set": func(v: String) -> void:
			ed.snapshot()
			ed.data.music = v if v != "auto" else ""
			AudioManager.play_music(v if v != "auto" else str(Themes.info(ed.data.theme)["music"])), "options": _pick_names(Themes.MUSIC, "auto")},
		{"label": "Done", "act": func() -> void:
			close_menu()
			AudioManager.play_music("editor")},
	], 280, Vector2(213, 60), "LEVEL SETTINGS")

func room_menu() -> void:
	close_menu()
	var r := ed.room
	_show([
		{"label": "Name", "value": func() -> String: return ed.room.title.left(16), "act": _text.bind("ROOM NAME", r.title, func(s: String) -> void:
			ed.snapshot()
			ed.room.title = s, room_menu)},
		{"label": "Look", "get": func() -> String: return ed.room.theme if ed.room.theme != "" else "same as level", "set": func(v: String) -> void:
			ed.snapshot()
			ed.room.theme = v if v != "same as level" else ""
			ed.refresh(), "options": ["same as level"] + Themes.names()},
		{"label": "Music", "get": func() -> String: return ed.room.music if ed.room.music != "" else "auto", "set": func(v: String) -> void:
			ed.snapshot()
			ed.room.music = v if v != "auto" else "", "options": _pick_names(Themes.MUSIC, "auto")},
		{"label": "Size ↘", "get": func() -> int: return ed.room.w, "set": func(v: int) -> void: ed.resize_room(v, ed.room.h), "min": 8, "max": 96},
		{"label": "Size ↙", "get": func() -> int: return ed.room.h, "set": func(v: int) -> void: ed.resize_room(ed.room.w, v), "min": 8, "max": 96},
		{"label": "Add 4 rows on ↖ side", "act": func() -> void: ed.resize_room(ed.room.w + 4, ed.room.h, 4, 0)},
		{"label": "Add 4 rows on ↗ side", "act": func() -> void: ed.resize_room(ed.room.w, ed.room.h + 4, 0, 4)},
		{"label": "Delete This Room", "act": func() -> void:
			close_menu()
			ed.remove_room()},
		{"label": "Done", "act": close_menu},
	], 260, Vector2(213, 28), "ROOM SETTINGS")

func object_menu(o: Dictionary) -> void:
	var info := ObjectDB.info(o["t"])
	var items: Array = []
	var change := func(k: String, v: Variant) -> void:
		var i := ed.room.objects.find(ed.selected)
		ed.snapshot()
		if i >= 0:
			ed.room.objects[i][k] = v
			ed.selected = ed.room.objects[i]
		ed.refresh_objects()
	for p: Array in info.get("props", []):
		var k: String = p[0]
		var item := {"label": p[1], "get": func() -> Variant: return ed.selected.get(k, p[3]), "set": func(v: Variant) -> void: change.call(k, v)}
		match p[2]:
			"int":
				item["min"] = p[4][0]
				item["max"] = p[4][1]
			"pick": item["options"] = p[4]
			"dir":
				item["options"] = Tiles.DIR_NAMES
				item["get"] = func() -> String: return Tiles.DIR_NAMES[int(ed.selected.get(k, p[3]))]
				item["set"] = func(v: String) -> void: change.call(k, Tiles.DIR_NAMES.find(v))
			"text":
				item = {"label": "Edit Message", "act": func() -> void: _text("MESSAGE", str(ed.selected.get(k, "")), func(s: String) -> void: change.call(k, s), Callable())}
		items.append(item)
	items.append({"label": "Lift", "get": func() -> int: return int(ed.selected.get("z", 0)), "set": func(v: int) -> void: change.call("z", v), "min": 0, "max": 10})
	if o["t"] == "door":
		items.append({"label": "Go to Partner", "act": func() -> void:
			var link := ed.data.door_partner(ed.room.id, ed.selected)
			if link.is_empty():
				toast("No partner yet.")
				return
			close_menu()
			ed.show_room(ed.data.room(link["room"]))
			ed._cam = IsoUtils.world_to_screen(Tiles.cell_center(link["door"]["x"], link["door"]["y"], 16))})
	items.append({"label": "Test From Here", "act": func() -> void: ed.play(Vector2i(ed.selected["x"], ed.selected["y"]))})
	items.append({"label": "Delete", "act": func() -> void:
		ed.delete_selected()
		close_menu()})
	var w := 200.0
	_show(items, w, Vector2(424 - w * 0.5, 21), str(info.get("name", "?")).to_upper(), 11)

# ------------------------------------------------------------------ text entry
var _text_done := Callable()
var _text_back := Callable()
var _text_title := ""

func _text(title: String, value: String, done: Callable, back: Callable) -> void:
	if menu:
		menu.active = false
	_text_done = done
	_text_back = back
	_edit = LineEdit.new()
	_edit.text = value
	_edit.max_length = 160
	_edit.add_theme_font_override("font", UI.font())
	_edit.add_theme_font_size_override("font_size", 8)
	var box := StyleBoxFlat.new()
	box.bg_color = Color.BLACK
	box.border_color = UI.GOLD
	box.set_border_width_all(1)
	box.set_content_margin_all(5)
	for s: String in ["normal", "focus"]:
		_edit.add_theme_stylebox_override(s, box)
	_edit.position = Vector2(53, 160)
	_edit.size = Vector2(320, 20)
	_edit.placeholder_text = title
	add_child(_edit)
	_edit.grab_focus()
	_edit.select_all()
	_edit.text_submitted.connect(func(_s: String) -> void: _finish_text(true))
	_edit.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			_finish_text(false))

func _finish_text(keep: bool) -> void:
	var e := _edit
	_edit = null
	var s := e.text.strip_edges()
	e.queue_free()
	if menu:
		menu.active = true
	if keep and s != "":
		_text_done.call(s)
		if _text_back.is_valid():
			_text_back.call()

const HELP := [
	["LEFT MOUSE", "use the tool / place"], ["RIGHT MOUSE", "erase"], ["CLICK AN OBJECT", "change its settings"], ["DRAG AN OBJECT", "move it"],
	["WASD / ARROWS", "look around"], ["WHEEL", "zoom out / in"], ["R", "turn ramps, doors, enemies"], ["Q / E", "height of new ground"],
	["B", "brush size"], ["F5", "play from the start"], ["F6", "play from the cursor"], ["ESC WHILE PLAYING", "back to the editor"],
]

func _draw_help() -> void:
	var r := Rect2(43, 24, 340, 198)
	UI.window(self, r, 0)
	UI.center(self, "HOW TO BUILD", Vector2(213, 33), UI.GOLD)
	for i in HELP.size():
		UI.text(self, HELP[i][0], Vector2(58, 48 + i * 11), UI.GOLD)
		UI.text(self, HELP[i][1], Vector2(200, 48 + i * 11))
	UI.center(self, "Jump clears 1 block, double jump clears 2.", Vector2(213, 184), UI.SKY)
	UI.center(self, "Two doors with the same number connect.", Vector2(213, 195), UI.SKY)
	UI.center(self, "Building needs a mouse. Gamepads work while testing.", Vector2(213, 206), UI.SKY)
