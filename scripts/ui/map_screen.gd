class_name MapScreen
extends Overlay

## Stitches every discovered room together along its doors, shows only what has been explored.

signal closed

const LINK := 6              ## cells left between joined rooms
var level: Level
var _offsets: Dictionary = {}
var _tex: Dictionary = {}
var _pan := Vector2.ZERO
var _goal := Vector2.ZERO

const COLORS := {
	"grass": Color("00a800"), "mine": Color("ac7c00"), "ice": Color("a4e4fc"), "keep": Color("bcbcbc"), "temple": Color("d8b8f8"),
}

func build() -> void:
	dim = 0.88
	_offsets = layout(level.data)
	for id: String in level.explored:
		_tex[id] = _render(id)
	var p := level.players[0].world_pos / Tiles.CELL
	_goal = _to(level.room.id, p.x, p.y)
	_pan = _goal

## Room positions on the map grid, found by walking through the doors from the first room.
static func layout(data: LevelData) -> Dictionary:
	var out := {}
	var boxes: Array[Rect2i] = []
	var queue: Array[String] = [data.first_room().id]
	out[queue[0]] = Vector2i.ZERO
	boxes.append(Rect2i(0, 0, data.room(queue[0]).w, data.room(queue[0]).h))
	while not queue.is_empty():
		var r := data.room(queue.pop_front())
		for o in r.objects:
			if o["t"] != "door":
				continue
			var link := data.door_partner(r.id, o)
			if link.is_empty() or out.has(link["room"]):
				continue
			var n := data.room(link["room"])
			var dir := -Tiles.DIRS[int(o.get("face", 2))]       # a door leads away from the side it faces
			var d: Dictionary = link["door"]
			var at: Vector2i = out[r.id] + Vector2i(o["x"], o["y"]) - Vector2i(d["x"], d["y"])
			for step in range(LINK, 200, 2):
				var spot := at + dir * step
				var box := Rect2i(spot, Vector2i(n.w, n.h))
				var free := true
				for b in boxes:
					free = free and not b.grow(2).intersects(box)
				if free:
					out[n.id] = spot
					boxes.append(box)
					break
			if out.has(n.id):
				queue.append(n.id)
	return out

func _to(id: String, x: float, y: float) -> Vector2:
	var o: Vector2i = _offsets.get(id, Vector2i.ZERO)
	return Vector2((o.x + x - o.y - y) * 2.0, o.x + x + o.y + y)

func _render(id: String) -> ImageTexture:
	var r := level.data.room(id)
	var seen: PackedByteArray = level.explored[id]
	var img := Image.create((r.w + r.h) * 2 + 4, r.w + r.h + 20, false, Image.FORMAT_RGBA8)
	var base: Color = COLORS.get(r.theme if r.theme != "" else level.data.theme, Color.WHITE)
	for y in r.h:
		for x in r.w:
			var t := r.tile(x, y)
			if seen[y * r.w + x] == 0 or t == Tiles.VOID:
				continue
			var h := r.height(x, y)
			var c := base.darkened(clampf(0.62 - h * 0.09, 0.0, 0.62)) if h < 7 else base.lightened(minf((h - 6) * 0.1, 0.6))
			if t == Tiles.WATER: c = Color("0058f8")
			elif t == Tiles.LAVA: c = Color("f83800")
			elif t == Tiles.RAIL: c = Color("f8b800")
			elif t == Tiles.SPIKES: c = Color("787878")
			if (x + y) & 1:
				c = c.darkened(0.12)
			img.fill_rect(Rect2i((x - y + r.h) * 2, x + y + 14 - h, 4, 2 + mini(h, 6)), c.darkened(0.45))
			img.fill_rect(Rect2i((x - y + r.h) * 2, x + y + 14 - h, 4, 2), c)
	return ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	super._process(delta)
	_goal += Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down")) * 170.0 * delta
	_pan = _pan.lerp(_goal, clampf(delta * 12.0, 0.0, 1.0))

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_goal -= event.relative
	elif event.is_action_pressed("map") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx("ui_cancel")
		closed.emit()

func _seen(id: String, o: Dictionary) -> bool:
	if not level.explored.has(id):
		return false
	var r := level.data.room(id)
	return (level.explored[id] as PackedByteArray)[int(o["y"]) * r.w + int(o["x"])] == 1

func _draw() -> void:
	shade()
	var c := Vector2(213, 122) - _pan.round()
	# links between discovered doors
	for r in level.data.rooms:
		for o in r.objects:
			if o["t"] == "door" and _seen(r.id, o) and _offsets.has(r.id):
				var link := level.data.door_partner(r.id, o)
				if link.is_empty() or not _seen(link["room"], link["door"]) or not _offsets.has(link["room"]):
					continue
				var a := c + _to(r.id, o["x"] + 0.5, o["y"] + 0.5) - Vector2(0, r.height(o["x"], o["y"]))
				var b := c + _to(link["room"], link["door"]["x"] + 0.5, link["door"]["y"] + 0.5) - Vector2(0, level.data.room(link["room"]).height(link["door"]["x"], link["door"]["y"]))
				draw_dashed_line(a, b, UI.GOLD if not o.get("secret", false) else UI.PINK, 1.0, 3.0)
	for r in level.data.rooms:
		if not _tex.has(r.id) or not _offsets.has(r.id):
			continue
		var at := c + _to(r.id, 0, 0)
		draw_texture(_tex[r.id], (at - Vector2(r.h * 2 + 2, 14)).round())
	for r in level.data.rooms:
		if not _tex.has(r.id) or not _offsets.has(r.id):
			continue
		for o in r.objects:
			if not _seen(r.id, o):
				continue
			var p := c + _to(r.id, o["x"] + 0.5, o["y"] + 0.5) - Vector2(0, r.height(o["x"], o["y"]))
			_marker(r, o, p)
		if r.title != "":
			var top := c + _to(r.id, r.w * 0.5, r.h * 0.5)
			UI.center(self, r.title, Vector2(top.x, top.y + (r.w + r.h) * 0.5 + 2), UI.SKY if r.id == level.room.id else UI.DIM)
	if int(clock * 4.0) % 4 != 3:
		for p in level.players:
			var w := p.world_pos / Tiles.CELL
			var at := c + _to(level.room.id, w.x, w.y) - Vector2(0, level.room.height(int(w.x), int(w.y)))
			Sprites.draw_icon(self, p.pose.who + "_default_head_1", Rect2(at - Vector2(7, 12), Vector2(14, 14)))
	draw_rect(Rect2(0, 0, 426, 18), Color.BLACK)
	draw_rect(Rect2(0, 18, 426, 1), UI.GOLD)
	UI.text(self, level.data.title, Vector2(8, 5), UI.GOLD)
	var n := level.relics.count(true)
	UI.right(self, "KEYS %d   RELICS %d/%d" % [level.keys, n, level.data.count("relic")], Vector2(418, 5))
	draw_rect(Rect2(0, 224, 426, 16), Color.BLACK)
	UI.center(self, InputManager.expand("{move}: LOOK AROUND     {map}: CLOSE"), Vector2(213, 228), UI.SKY)

func _marker(r: RoomData, o: Dictionary, p: Vector2) -> void:
	var k := "%s|%s@%d,%d" % [r.id, o["t"], o["x"], o["y"]]
	match o["t"]:
		"door":
			var link := level.data.door_partner(r.id, o)
			var locked: bool = o.get("locked", false) and not level.memory.get("pair|%d" % int(o.get("pair", 1)), false)
			var col := UI.PINK if locked else (UI.WHITE if not link.is_empty() and level.explored.has(link["room"]) else UI.GOLD)
			draw_rect(Rect2(p.round() - Vector2(3, 6), Vector2(6, 7)), Color.BLACK)
			draw_rect(Rect2(p.round() - Vector2(2, 5), Vector2(4, 5)), col)
			if not locked and col == UI.GOLD and int(clock * 3.0) % 2 == 0:
				UI.text(self, "?", p - Vector2(3, 16), UI.GOLD)
		"checkpoint":
			draw_rect(Rect2(p.round() - Vector2(2, 5), Vector2(4, 4)), UI.GREEN if level.memory.has(k) else UI.DIM)
		"goal":
			UI.text(self, "★", p - Vector2(4, 9), UI.GOLD if str(o.get("exit", "normal")) == "normal" else UI.PINK)
		"key", "relic":
			if not level.memory.has(k):
				Sprites.draw_icon(self, o["t"] + "_0", Rect2(p - Vector2(5, 10), Vector2(10, 10)))
