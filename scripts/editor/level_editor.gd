class_name LevelEditor
extends Node2D

## Point-and-click level maker. Left mouse uses the current tool, right mouse erases, and
## clicking something already placed picks it up (drag) or opens its settings (click).
## Playtests run the real Level scene on a copy, so nothing done while testing changes the level.

enum Tool { DRAW, ERASE, FILL, RECT, RAISE, LOWER, SELECT, PICK }
const MAX_UNDO := 80

## Ground palette: [label, tile (first of four when it can be turned)]
const GROUND: Array = [
	["Ground", Tiles.GROUND, false], ["Path", Tiles.PATH, false], ["Ramp", Tiles.RAMP_N_LO, true], ["Ice", Tiles.ICE, false],
	["Mud", Tiles.MUD, false], ["Crumbling Floor", Tiles.CRUMBLE, false], ["Spikes", Tiles.SPIKES, false], ["Water", Tiles.WATER, false],
	["Lava", Tiles.LAVA, false], ["Conveyor", Tiles.BELT_N, true], ["Dash Pad", Tiles.DASH_N, true], ["Rail", Tiles.RAIL, false],
]

var data: LevelData
var room: RoomData
var terrain: Terrain
var camera: Camera2D
var ui: EditorUI
var tool: Tool = Tool.DRAW
var category := "Ground"
var brush := "Ground"            ## name in GROUND, or an ObjectDB type
var turn := 1                    ## direction for ramps, belts, dash pads and facing objects
var size := 1
var brush_h := 1
var hover := Vector2i(-1, -1)
var selected: Dictionary = {}
var dirty := false
var testing: Level = null
var rect_from := Vector2i(-1, -1)

var _markers: Dictionary = {}    ## object dictionary index -> marker
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []
var _stroke := false
var _stroke_erase := false
var _stroke_h := -1
var _touched: Dictionary = {}
var _drag: Dictionary = {}
var _drag_from := Vector2i.ZERO
var _drag_moved := false
var _panning := false
var _cam := Vector2.ZERO
var _cams: Dictionary = {}
var _world: Node2D

func _ready() -> void:
	_world = Node2D.new()
	add_child(_world)
	terrain = Terrain.new()
	terrain.show_empty = true
	terrain.ledges = true
	_world.add_child(terrain)
	camera = Camera2D.new()
	_world.add_child(camera)
	camera.make_current()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = EditorUI.new()
	ui.ed = self
	layer.add_child(ui)
	var l: LevelData = null
	if GameState.edit_path != "":
		l = LevelData.load_file(GameState.edit_path)
	open(l if l else LevelData.blank())
	AudioManager.play_music("editor")
	if l == null:
		ui.toast("Pick a tile below and draw. Press PLAY any time!")

func open(l: LevelData) -> void:
	data = l
	_undo.clear()
	_redo.clear()
	_cams.clear()
	dirty = false
	room = null
	show_room(l.first_room())

func show_room(r: RoomData) -> void:
	if room:
		_cams[room.id] = _cam
	room = r
	selected = {}
	refresh()
	if _cams.has(r.id):
		_cam = _cams[r.id]
	else:
		var focus := Vector2i(r.w / 2, r.h / 2)
		for o in r.objects:
			if o["t"] in ["start", "door"]:
				focus = Vector2i(o["x"], o["y"])
				break
		_cam = IsoUtils.world_to_screen(Tiles.cell_center(focus.x, focus.y, 16))

func refresh() -> void:
	terrain.show_room(room, room.theme if room.theme != "" else data.theme)
	refresh_objects()

func refresh_objects() -> void:
	for m: Node in _markers.values():
		m.queue_free()
	_markers.clear()
	for i in room.objects.size():
		var m := ObjectMarker.new()
		_world.add_child(m)
		m.place(room.objects[i], terrain)
		_markers[i] = m

# ------------------------------------------------------------------ undo
func snapshot() -> void:
	_undo.append({"level": data.to_dict(), "room": room.id, "path": data.path})
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()
	_redo.clear()
	dirty = true

func undo() -> void:
	_restore(_undo, _redo)

func redo() -> void:
	_restore(_redo, _undo)

func can_undo() -> bool:
	return not _undo.is_empty()

func can_redo() -> bool:
	return not _redo.is_empty()

func _restore(from: Array[Dictionary], to: Array[Dictionary]) -> void:
	if from.is_empty() or _stroke or not _drag.is_empty():
		return
	to.append({"level": data.to_dict(), "room": room.id, "path": data.path})
	var s: Dictionary = from.pop_back()
	data = LevelData.from_dict(s["level"])
	data.path = s["path"]
	room = data.room(s["room"]) if data.room(s["room"]) else data.rooms[0]
	selected = {}
	ui.close_menu()
	refresh()
	dirty = true
	AudioManager.play_sfx("ui_move")

# ------------------------------------------------------------------ frame and input
func _process(delta: float) -> void:
	if testing:
		return
	if not ui.typing() and ui.menu == null:
		var d := Vector2.ZERO
		if not Input.is_key_pressed(KEY_CTRL):
			d = Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
		_cam += d * 260.0 * delta / camera.zoom.x
	var c := IsoUtils.world_to_screen(Tiles.cell_center(room.w * 0.5, room.h * 0.5))
	var reach := Vector2((room.w + room.h) * 8.0, (room.w + room.h) * 4.0) + Vector2(60, 90)
	_cam = _cam.clamp(c - reach, c + reach)
	camera.position = _cam.round()
	terrain.set_camera(camera.position)
	hover = pick_cell(mouse_world(), _stroke_h if _stroke or rect_from.x >= 0 else -1)
	queue_redraw()
	ui.queue_redraw()

func mouse_world() -> Vector2:
	return (ui.pointer - UI.SCREEN * 0.5) / camera.zoom + camera.position

## Cell under a point. With a fixed height the point is projected on that level,
## which keeps strokes level while dragging over edges.
func pick_cell(p: Vector2, fixed_h: int = -1) -> Vector2i:
	if fixed_h >= 0:
		return _plane(p, fixed_h * Tiles.BLOCK)
	for z in range(Tiles.MAX_HEIGHT * 16, -1, -4):
		var c := _plane(p, z)
		if room.tile(c.x, c.y) != Tiles.VOID and room.height(c.x, c.y) * 16 >= z:
			return c
	return _plane(p, brush_h * Tiles.BLOCK)

func _plane(p: Vector2, z: float) -> Vector2i:
	var q := p + Vector2(0, z)
	return Vector2i(floori((q.x / 16.0 + q.y / 8.0) * 0.5), floori((q.y / 8.0 - q.x / 16.0) * 0.5))

func _unhandled_input(event: InputEvent) -> void:
	if testing or TransitionManager.busy():
		return
	if event is InputEventMouseButton:
		_button(event)
	elif event is InputEventMouseMotion:
		if _panning:
			_cam -= event.relative / camera.zoom.x
		elif _stroke:
			_paint_line(event)
		elif not _drag.is_empty():
			_move_drag()
	elif event is InputEventKey and event.pressed:
		_key(event)

func _button(e: InputEventMouseButton) -> void:
	hover = pick_cell(mouse_world())
	if e.button_index == MOUSE_BUTTON_MIDDLE:
		_panning = e.pressed
	elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
		set_zoom(1.0)
	elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
		set_zoom(0.5)
	elif e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed and Input.is_key_pressed(KEY_SPACE):
			_panning = true
		elif e.pressed:
			ui.close_menu()
			_press()
		else:
			_panning = false
			_release()
	elif e.button_index == MOUSE_BUTTON_RIGHT:
		if e.pressed:
			ui.close_menu()
			_begin(true)
		else:
			_release()

func set_zoom(z: float) -> void:
	camera.zoom = Vector2(z, z)

func object_at(c: Vector2i) -> Dictionary:
	for o in room.objects:
		if o["x"] == c.x and o["y"] == c.y:
			return o
	return {}

## Clicking works on the sprite too, not just on the floor cell below it.
func object_under_mouse() -> Dictionary:
	var p := mouse_world()
	var best := {}
	var best_z := -1
	for i: int in _markers:
		var m: ObjectMarker = _markers[i]
		if Rect2(m.position + Vector2(-9, -22), Vector2(18, 25)).has_point(p) and m.z_index > best_z:
			best = room.objects[i]
			best_z = m.z_index
	return best if not best.is_empty() else object_at(hover)

func brush_is_object() -> bool:
	return category != "Ground"

func _press() -> void:
	var o := object_under_mouse()
	match tool:
		Tool.DRAW, Tool.SELECT:
			if not o.is_empty() and (brush_is_object() or tool == Tool.SELECT):
				_drag = o
				_drag_from = Vector2i(o["x"], o["y"])
				_drag_moved = false
				return
			if tool == Tool.SELECT:
				selected = {}
				_panning = true
			elif brush_is_object():
				_place_object(hover)
			else:
				_begin(false)
		Tool.ERASE:
			_begin(true)
		Tool.RAISE, Tool.LOWER:
			_begin(false)
		Tool.FILL:
			_fill(hover)
		Tool.RECT:
			rect_from = hover
			_stroke_h = room.height(hover.x, hover.y) if room.tile(hover.x, hover.y) != Tiles.VOID else brush_h
		Tool.PICK:
			_pick(o)

func _begin(erase: bool) -> void:
	snapshot()
	_stroke = true
	_stroke_erase = erase
	_touched.clear()
	var solid := room.tile(hover.x, hover.y) != Tiles.VOID
	if not erase and solid:
		brush_h = room.height(hover.x, hover.y)
	_stroke_h = room.height(hover.x, hover.y) if solid else brush_h
	if erase:
		var o := object_under_mouse()
		if not o.is_empty():
			_erase_object(o)
			_stroke = false
			return
	_paint(hover)

func _paint_line(e: InputEventMouseMotion) -> void:
	var b := mouse_world()
	var a := b - e.relative / camera.zoom.x
	var n := maxi(int(a.distance_to(b) / 5.0), 1)
	for i in range(1, n + 1):
		_paint(pick_cell(a.lerp(b, float(i) / n), _stroke_h))

func brush_cells(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var o := (size - 1) / 2
	for y in size:
		for x in size:
			out.append(c + Vector2i(x - o, y - o))
	return out

func _paint(at: Vector2i) -> void:
	for c in brush_cells(at):
		if not room.inside(c.x, c.y) or _touched.has(c):
			continue
		_touched[c] = true
		var t := room.tile(c.x, c.y)
		var h := room.height(c.x, c.y)
		if _stroke_erase:
			terrain.set_cell(c.x, c.y, 0, Tiles.VOID)
			var o := object_at(c)
			if not o.is_empty():
				room.objects.erase(o)
		elif tool == Tool.RAISE or tool == Tool.LOWER:
			var up := tool == Tool.RAISE
			if t == Tiles.VOID:
				if up:
					terrain.set_cell(c.x, c.y, brush_h, Tiles.GROUND)
			else:
				terrain.set_cell(c.x, c.y, clampi(h + (1 if up else -1), 0, Tiles.MAX_HEIGHT), t)
		else:
			_put_tile(c, h if t != Tiles.VOID else _stroke_h)
	AudioManager.play_sfx("erase" if _stroke_erase else "place", -8.0)
	refresh_objects()

func current_tile() -> int:
	for g: Array in GROUND:
		if g[0] == brush:
			if g[0] == "Ramp":
				return Tiles.RAMP_N_LO + turn * 2
			return int(g[1]) + (turn if g[2] else 0)
	return Tiles.GROUND

func _put_tile(c: Vector2i, h: int) -> void:
	var t := current_tile()
	terrain.set_cell(c.x, c.y, h, t)
	if Tiles.is_ramp(t):            # a ramp is always two cells long
		var n := c + Tiles.DIRS[turn]
		if room.inside(n.x, n.y):
			_touched[n] = true
			terrain.set_cell(n.x, n.y, h, t + 1)

func _fill(from: Vector2i) -> void:
	if not room.inside(from.x, from.y) or brush_is_object():
		return
	snapshot()
	var t := room.tile(from.x, from.y)
	var h := room.height(from.x, from.y)
	var to := current_tile()
	if Tiles.is_ramp(to):
		to = Tiles.GROUND
	var todo: Array[Vector2i] = [from]
	var seen := {from: true}
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		room.put(c.x, c.y, h if t != Tiles.VOID else brush_h, to)
		for d in Tiles.DIRS:
			var n := c + d
			if room.inside(n.x, n.y) and not seen.has(n) and room.tile(n.x, n.y) == t and (t == Tiles.VOID or room.height(n.x, n.y) == h):
				seen[n] = true
				todo.append(n)
	terrain.rebuild()
	refresh_objects()
	AudioManager.play_sfx("place")

func _pick(o: Dictionary) -> void:
	if not o.is_empty():
		category = ObjectDB.info(o["t"])["cat"]
		brush = o["t"]
		turn = int(o.get("face", turn))
	elif room.tile(hover.x, hover.y) != Tiles.VOID:
		var t := room.tile(hover.x, hover.y)
		category = "Ground"
		brush_h = room.height(hover.x, hover.y)
		for g: Array in GROUND:
			var span := 8 if g[0] == "Ramp" else (4 if g[2] else 1)
			if t >= g[1] and t < int(g[1]) + span:
				brush = g[0]
				if g[2]:
					turn = (t - int(g[1])) / (2 if g[0] == "Ramp" else 1)
	else:
		return
	tool = Tool.DRAW
	AudioManager.play_sfx("ui_accept")

func _release() -> void:
	if rect_from.x >= 0 or tool == Tool.RECT and _stroke_h >= 0 and not _stroke:
		snapshot()
		_touched.clear()
		var a := rect_from.min(hover)
		var b := rect_from.max(hover)
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				if room.inside(x, y) and not _touched.has(Vector2i(x, y)):
					if brush_is_object():
						_add_object(Vector2i(x, y))
					else:
						_put_tile(Vector2i(x, y), _stroke_h)
		rect_from = Vector2i(-1, -1)
		refresh_objects()
		AudioManager.play_sfx("place")
	_stroke = false
	_stroke_h = -1
	if not _drag.is_empty():
		var o := _drag
		_drag = {}
		if _drag_moved:
			AudioManager.play_sfx("place")
		else:
			select(o)

# ------------------------------------------------------------------ objects
func select(o: Dictionary) -> void:
	selected = o
	ui.object_menu(o)

func _move_drag() -> void:
	var c := hover
	if c == Vector2i(_drag["x"], _drag["y"]) or not room.inside(c.x, c.y) or not object_at(c).is_empty():
		return
	if not _drag_moved:
		var i := room.objects.find(_drag)
		snapshot()
		_drag = room.objects[i]
		_drag_moved = true
	_drag["x"] = c.x
	_drag["y"] = c.y
	refresh_objects()

func _place_object(c: Vector2i) -> void:
	if not room.inside(c.x, c.y):
		return
	snapshot()
	var o := _add_object(c)
	refresh_objects()
	AudioManager.play_sfx("place")
	if brush == "door":
		var link := data.door_partner(room.id, o)
		ui.toast("Door %d is connected!" % o["pair"] if not link.is_empty() else "Door %d: now place its partner, here or in another room." % o["pair"])

func _add_object(c: Vector2i) -> Dictionary:
	var old := object_at(c)
	if not old.is_empty():
		room.objects.erase(old)
	if ObjectDB.info(brush).get("unique", false):
		for r in data.rooms:
			r.objects = r.objects.filter(func(q: Dictionary) -> bool: return q["t"] != brush)
	var o := {"t": brush, "x": c.x, "y": c.y}
	o.merge(ObjectDB.defaults(brush))
	if o.has("face"):
		o["face"] = turn
	if brush == "door":
		o["pair"] = _free_pair()
	elif brush == "relic":
		o["index"] = mini(data.count("relic") + 1, 3)
	if room.tile(c.x, c.y) == Tiles.VOID and brush not in ["platform", "lantern", "coin", "buzzfly"]:
		terrain.set_cell(c.x, c.y, brush_h, Tiles.GROUND)
	room.objects.append(o)
	return o

func _free_pair() -> int:
	var used := {}
	for r in data.rooms:
		for o in r.objects:
			if o["t"] == "door":
				used[int(o["pair"])] = int(used.get(int(o["pair"]), 0)) + 1
	for p: int in used:
		if used[p] == 1:
			return p
	var n := 1
	while used.has(n):
		n += 1
	return n

func _erase_object(o: Dictionary) -> void:
	room.objects.erase(o)
	selected = {}
	refresh_objects()
	AudioManager.play_sfx("erase")

func delete_selected() -> void:
	if selected.is_empty():
		return
	var i := room.objects.find(selected)
	snapshot()
	if i >= 0:
		_erase_object(room.objects[i])

func rotate_brush() -> void:
	turn = (turn + 1) % 4
	if not selected.is_empty() and selected.has("face"):
		snapshot()
		selected["face"] = (int(selected["face"]) + 1) % 4
		refresh_objects()
	AudioManager.play_sfx("ui_move")

# ------------------------------------------------------------------ keys
func _key(e: InputEventKey) -> void:
	if ui.typing():
		return
	if e.ctrl_pressed:
		match e.physical_keycode:
			KEY_Z:
				if e.shift_pressed: redo()
				else: undo()
			KEY_Y: redo()
			KEY_S: save()
		return
	if e.echo:
		return
	match e.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
			set_tool((e.physical_keycode - KEY_1) as Tool)
		KEY_R: rotate_brush()
		KEY_Q: brush_h = maxi(brush_h - 1, 0)
		KEY_E: brush_h = mini(brush_h + 1, Tiles.MAX_HEIGHT)
		KEY_B: size = size % 4 + 1
		KEY_G: toggle_grid()
		KEY_F5, KEY_ENTER: play()
		KEY_F6: play(hover)
		KEY_DELETE: delete_selected()
		KEY_F1: ui.help_menu()
		KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if ui.menu: ui.close_menu()
			else: ui.main_menu()

func set_tool(t: Tool) -> void:
	tool = t
	AudioManager.play_sfx("ui_move")

func toggle_grid() -> void:
	terrain.show_empty = not terrain.show_empty
	terrain.rebuild()

# ------------------------------------------------------------------ rooms
func add_room() -> void:
	snapshot()
	var n := 2
	while data.room("room%d" % n):
		n += 1
	var r := RoomData.create("room%d" % n, 24, 24)
	r.title = "Room %d" % n
	for y in range(8, 16):
		for x in range(8, 16):
			r.put(x, y, 1, Tiles.GROUND)
	data.rooms.append(r)
	show_room(r)
	ui.toast("New room. Join it to the others with a pair of doors.")

func remove_room() -> void:
	if data.rooms.size() < 2:
		ui.toast("A level needs at least one room.")
		return
	snapshot()
	data.rooms.erase(room)
	room = null
	show_room(data.rooms[0])

func step_room(d: int) -> void:
	ui.close_menu()
	show_room(data.rooms[posmod(data.rooms.find(room) + d, data.rooms.size())])
	AudioManager.play_sfx("ui_move")

func resize_room(w: int, h: int, dx: int = 0, dy: int = 0) -> void:
	snapshot()
	room.resize(clampi(w, 8, 96), clampi(h, 8, 96), dx, dy)
	refresh()

# ------------------------------------------------------------------ play, save, leave
func play(from: Vector2i = Vector2i(-1, -1)) -> void:
	if testing:
		return
	ui.close_menu()
	if data.count("start") == 0 and from.x < 0:
		ui.toast("Place a START first (Basics tab).")
		AudioManager.play_sfx("ui_error")
		return
	if from.x >= 0 and room.tile(from.x, from.y) == Tiles.VOID:
		ui.toast("Point at solid ground to test from there.")
		return
	data_draft()
	testing = Level.new()
	testing.playtest = true
	testing.data = LevelData.from_dict(data.to_dict())
	testing.playtest_ended.connect(_test_over)
	var copy := testing.data
	testing.data = null
	_world.visible = false
	ui.visible = false
	set_process(false)
	queue_redraw()
	add_child(testing)
	testing.begin(copy, room.id if from.x >= 0 else "", from)

func data_draft() -> void:
	var keep := data.path
	data.save_file("user://editor_draft.json")
	data.path = keep

func _test_over(result: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	testing.queue_free()
	testing = null
	_world.visible = true
	ui.visible = true
	set_process(true)
	camera.make_current()
	refresh()
	AudioManager.play_music("editor")
	if result == "cleared":
		ui.toast("You cleared it! This level can be finished.")

func can_edit_project_files() -> bool:
	return OS.has_feature("editor")

func save() -> bool:
	var p := data.path
	if p == "" or (p.begins_with("res://") and not can_edit_project_files()):
		var base := data.title.to_lower().validate_filename().replace(" ", "_")
		if base == "":
			base = "level"
		p = "%s/%s.json" % [LevelData.USER_DIR, base]
		var n := 2
		while FileAccess.file_exists(p):
			p = "%s/%s_%d.json" % [LevelData.USER_DIR, base, n]
			n += 1
	if not data.save_file(p):
		ui.toast("Could not save the file!")
		AudioManager.play_sfx("ui_error")
		return false
	dirty = false
	var warn := data.problems()
	ui.toast("Saved." if warn.is_empty() else "Saved. Note: " + warn[0])
	AudioManager.play_sfx("save")
	return true

# ------------------------------------------------------------------ overlay drawing (cursor and labels)
func _diamond(c: Vector2i, h: float, color: Color) -> void:
	var p := Vector2((c.x - c.y) * 16, (c.x + c.y) * 8 - h)
	draw_polyline(PackedVector2Array([p, p + Vector2(16, 8), p + Vector2(0, 16), p + Vector2(-16, 8), p]), color, 1.0)

func _draw() -> void:
	z_index = 4090
	if testing:
		return
	if not ui.mouse_over():
		var col := UI.PINK if tool == Tool.ERASE or _stroke_erase and _stroke else UI.WHITE
		if rect_from.x >= 0:
			var a := rect_from.min(hover)
			var b := rect_from.max(hover)
			for y in range(a.y, b.y + 1):
				for x in range(a.x, b.x + 1):
					if room.inside(x, y):
						_diamond(Vector2i(x, y), _stroke_h * 16, UI.GOLD)
		else:
			for c in brush_cells(hover) if tool in [Tool.DRAW, Tool.ERASE, Tool.RAISE, Tool.LOWER] and not (brush_is_object() and tool == Tool.DRAW) else [hover] as Array[Vector2i]:
				if room.inside(c.x, c.y):
					var solid := room.tile(c.x, c.y) != Tiles.VOID
					_diamond(c, (room.height(c.x, c.y) if solid else brush_h) * 16, col)
	for i in room.objects.size():
		var o: Dictionary = room.objects[i]
		if not _markers.has(i):
			continue
		var p: Vector2 = (_markers[i] as Node2D).position
		match str(o["t"]):
			"door":
				UI.center(self, str(o.get("pair", 1)), p + Vector2(0, -40), UI.PINK if data.door_partner(room.id, o).is_empty() else UI.GOLD)
			"switch", "gate":
				UI.center(self, "CH%d" % int(o.get("ch", 1)), p + Vector2(0, -34 if o["t"] == "gate" else -16), UI.GREEN)
			"platform":
				var d := Vector3(int(o.get("dx", 0)) * 2, int(o.get("dy", 0)) * 2, int(o.get("dz", 0)) * 16)
				var q := p + IsoUtils.world_to_screen(d)
				draw_dashed_line(p, q, UI.GOLD, 1.0, 4.0)
				draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), UI.GOLD)
			"cart", "boulder":
				var f := IsoUtils.world_to_screen(Vector3(Tiles.DIRS[int(o.get("face", 1))].x, Tiles.DIRS[int(o.get("face", 1))].y, 0)).normalized()
				draw_line(p + Vector2(0, -8), p + Vector2(0, -8) + f * 22.0, UI.GOLD, 1.0)
		if o == selected and int(Time.get_ticks_msec() / 200) % 2 == 0:
			draw_rect(Rect2(p + Vector2(-12, -26), Vector2(24, 30)), UI.GOLD, false, 1.0)
