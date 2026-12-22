class_name RoomData
extends RefCounted

## One room (segment) of a level: a grid of cells plus the objects placed on it.

var id := "main"
var title := ""
var theme := ""       ## empty = use the level's theme
var music := ""       ## empty = use the level's music
var w := 16
var h := 16
var heights := PackedByteArray()
var tiles := PackedByteArray()
var objects: Array[Dictionary] = []   ## {"t": type, "x": cell, "y": cell, "z": blocks above ground, ...props}

static func create(room_id: String, width: int, height: int) -> RoomData:
	var r := RoomData.new()
	r.id = room_id
	r.w = width
	r.h = height
	r.heights.resize(width * height)
	r.tiles.resize(width * height)
	return r

func inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h

func tile(x: int, y: int) -> int:
	return tiles[y * w + x] if inside(x, y) else Tiles.VOID

func height(x: int, y: int) -> int:
	return heights[y * w + x] if inside(x, y) else 0

func put(x: int, y: int, height_blocks: int, type: int) -> void:
	if inside(x, y):
		heights[y * w + x] = clampi(height_blocks, 0, Tiles.MAX_HEIGHT)
		tiles[y * w + x] = type

## Grow or shrink the grid, keeping content. dx, dy shift existing cells.
func resize(nw: int, nh: int, dx: int = 0, dy: int = 0) -> void:
	var old_h := heights
	var old_t := tiles
	var ow := w
	var oh := h
	heights = PackedByteArray()
	tiles = PackedByteArray()
	heights.resize(nw * nh)
	tiles.resize(nw * nh)
	w = nw
	h = nh
	for y in oh:
		for x in ow:
			if inside(x + dx, y + dy):
				heights[(y + dy) * nw + x + dx] = old_h[y * ow + x]
				tiles[(y + dy) * nw + x + dx] = old_t[y * ow + x]
	var kept: Array[Dictionary] = []
	for o in objects:
		o["x"] = int(o["x"]) + dx
		o["y"] = int(o["y"]) + dy
		if inside(o["x"], o["y"]):
			kept.append(o)
	objects = kept

func to_dict() -> Dictionary:
	var hr: Array[String] = []
	var tr: Array[String] = []
	for y in h:
		var a := ""
		var b := ""
		for x in w:
			a += Tiles.HEIGHT_CHARS[heights[y * w + x]]
			b += Tiles.CHARS[tiles[y * w + x]]
		hr.append(a)
		tr.append(b)
	var out := {"id": id, "title": title, "w": w, "h": h, "heights": hr, "tiles": tr, "objects": objects.duplicate(true)}
	if theme != "":
		out["theme"] = theme
	if music != "":
		out["music"] = music
	return out

static func from_dict(d: Dictionary) -> RoomData:
	var width := clampi(int(d.get("w", 16)), 4, 96)
	var height_cells := clampi(int(d.get("h", 16)), 4, 96)
	var r := create(str(d.get("id", "main")), width, height_cells)
	r.title = str(d.get("title", ""))
	r.theme = str(d.get("theme", ""))
	r.music = str(d.get("music", ""))
	var hr: Array = d.get("heights", [])
	var tr: Array = d.get("tiles", [])
	for y in mini(height_cells, tr.size()):
		var a := str(hr[y]) if y < hr.size() else ""
		var b := str(tr[y])
		for x in mini(width, b.length()):
			r.tiles[y * width + x] = Tiles.from_char(b[x])
			if x < a.length():
				r.heights[y * width + x] = clampi(Tiles.HEIGHT_CHARS.find(a[x]), 0, Tiles.MAX_HEIGHT)
	for o: Variant in d.get("objects", []):
		if o is Dictionary and o.has("t"):
			var e: Dictionary = (o as Dictionary).duplicate(true)
			for k: String in e:   # JSON has no integers; restore them so counters stay clean
				if e[k] is float and e[k] == floorf(e[k]):
					e[k] = int(e[k])
			e["x"] = int(e.get("x", 0))
			e["y"] = int(e.get("y", 0))
			r.objects.append(e)
	return r
