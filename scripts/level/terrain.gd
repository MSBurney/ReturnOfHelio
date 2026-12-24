class_name Terrain
extends Node2D

## Draws a room's height map as isometric blocks. Cells are baked into 8x8 chunks that are only
## redrawn when a cell changes, so room size barely affects performance.

const CHUNK := 8
const SLOT := 32
const SHEET_COLS := 16
const REACH := 2                 ## a double jump, in blocks
const REACH_SERPENT := 4
const GAP := 3                   ## cells, a gap everybody can cross while jumping up, see the test "ledges"

# Slot numbers in terrain_<theme>.png (see tools/art/gen_terrain.py).
enum Slot {
	TOP_A = 0, TOP_B = 3, PATH = 6, ICE = 8, CRUMBLE = 10, MUD = 12, SPIKES = 14, EMPTY = 15,
	CAP = 16, MID = 18, FADE = 21, FOAM = 24, PATH_CAP = 25, PATH_MID = 26, ICE_CAP = 27, ICE_MID = 28,
	WATER = 32, LAVA = 36, WATERFALL = 40, LAVAFALL = 44, BELT = 48, RAMP = 64,
	EDGE_W = 80, EDGE_N = 81, EDGE_S = 82, EDGE_E = 83, SHADE_W = 84, SHADE_N = 85, RAIL = 86, TUFT = 96, DASH = 100,
	SALT_FACE = 112, WEED_FACE = 114, SALT = 116, WEED = 120, WEED_BAND = 124,
}

var room: RoomData
var theme := "grass"
var show_empty := false          ## editor: outline empty cells
## What grows on ledges tells how high they are, seen from the ground right below: white salt where a
## double jump gets up, purple nightweed where it does not. For places people jump around in.
var ledges := false
var climb := REACH               ## blocks the heroes can jump just now, see set_climb()
var band := -99                  ## flying levels: nightweed grows around the walls at this block level
var heightmap: ImageTexture
var _img: Image
var _tex: Texture2D
var _chunks: Dictionary = {}
var _backdrop: Node2D
var _bg_mat: ShaderMaterial
var _sea := true
var _tall: Dictionary = {}       ## chunks with ledges that only the Serpent can jump onto

class Chunk extends Node2D:
	var owner_terrain: Terrain
	var origin := Vector2i.ZERO
	func _draw() -> void:
		owner_terrain._draw_chunk(self, origin)

class Backdrop extends Node2D:
	var tex: Texture2D
	func _draw() -> void:
		draw_texture_rect(tex, Rect2(-480, -300, 960, 600), true)

func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terrain.gdshader")
	material = m

func show_room(r: RoomData, room_theme: String) -> void:
	room = r
	theme = room_theme if Themes.ALL.has(room_theme) else "grass"
	var info := Themes.info(theme)
	_tex = load("res://assets/gfx/terrain_%s.png" % info.get("tiles", theme))
	_sea = info["void"] == "sea"
	if _backdrop == null:
		_backdrop = Backdrop.new()
		_backdrop.z_index = -100
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = load("res://shaders/backdrop.gdshader")
		_backdrop.material = _bg_mat
		add_child(_backdrop)
	(_backdrop as Backdrop).tex = load("res://assets/gfx/bg_%s.png" % info["bg"])
	_backdrop.queue_redraw()
	_bg_mat.set_shader_parameter("parallax", info["parallax"])
	for k: String in ["shade", "light"]:
		(material as ShaderMaterial).set_shader_parameter(k, info[k])
	rebuild()

func rebuild() -> void:
	for c: Node in _chunks.values():
		c.queue_free()
	_chunks.clear()
	_tall.clear()
	_img = Image.create(room.w, room.h, false, Image.FORMAT_RGBA8)
	for y in room.h:
		for x in room.w:
			_write_height(x, y)
	heightmap = ImageTexture.create_from_image(_img)
	_publish()
	for cy in range(0, ceili(float(room.h) / CHUNK)):
		for cx in range(0, ceili(float(room.w) / CHUNK)):
			var c := Chunk.new()
			c.owner_terrain = self
			c.origin = Vector2i(cx, cy)
			c.z_index = -90 + cx + cy     # chunks nearer the viewer paint over the ones behind
			c.use_parent_material = true
			add_child(c)
			_chunks[c.origin] = c

func set_camera(center: Vector2) -> void:
	if _backdrop:
		_backdrop.position = center.round()
		_bg_mat.set_shader_parameter("scroll", center.round())

## For very long rooms: only the chunks within reach (in cells) of a cell are shown, and so drawn.
func show_only_near(cell: Vector2i, reach: int) -> void:
	for o: Vector2i in _chunks:
		var near := absi(o.y * CHUNK + CHUNK / 2 - cell.y) <= reach + CHUNK / 2
		if (_chunks[o] as Node2D).visible != near:
			(_chunks[o] as Node2D).visible = near

## Ground below this height (in blocks) lies in the shade, ground above it in the light. strength 0: off.
func set_eye_level(blocks: float, strength: float = 1.0) -> void:
	var m := material as ShaderMaterial
	m.set_shader_parameter("eye", blocks)
	m.set_shader_parameter("depth", strength)

## The Serpent jumps higher, so for it the salt line lies higher too.
func set_climb(blocks: int) -> void:
	if blocks == climb:
		return
	climb = blocks
	for o: Vector2i in _tall:
		(_chunks[o] as Node2D).queue_redraw()

## Change one cell during play or while editing.
func set_cell(x: int, y: int, h: int, t: int) -> void:
	if not room.inside(x, y):
		return
	room.put(x, y, h, t)
	_write_height(x, y)
	heightmap.update(_img)
	_publish()
	for d: Vector2i in [Vector2i.ZERO, Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]:
		var c: Variant = _chunks.get(Vector2i(floori(float(x + d.x) / CHUNK), floori(float(y + d.y) / CHUNK)))
		if c:
			(c as Node2D).queue_redraw()

func _publish() -> void:
	var top := 0
	for i in room.w * room.h:
		if room.tiles[i] != Tiles.VOID:
			top = maxi(top, room.heights[i])
	var m := Sprites.material()
	m.set_shader_parameter("heightmap", heightmap)
	m.set_shader_parameter("room", Vector2(room.w, room.h))
	m.set_shader_parameter("max_height", top * Tiles.BLOCK + Tiles.BLOCK)

func _write_height(x: int, y: int) -> void:
	var t := room.tile(x, y)
	var z := -1024.0
	var ramp := 0
	if t != Tiles.VOID:
		z = room.height(x, y) * Tiles.BLOCK
		if Tiles.is_liquid(t):
			z -= 8.0
		elif Tiles.is_ramp(t):
			ramp = Tiles.ramp_dir(t) + 1
			if Tiles.ramp_is_high(t):
				z += 8.0
	_img.set_pixel(x, y, Color8(int((z + 1024.0) / 8.0), ramp, 0, 255))

## Is a point out of sight behind taller ground? The same walk toward the viewer as in entity.gdshader.
func hides(p: Vector3) -> bool:
	for i in range(1, 60):
		var s := i * 0.5
		if height_at(p.x + s, p.y + s) > p.z + s * 8.0 + 1.0:
			return true
	return false

func height_at(x: float, y: float) -> float:
	var cx := floori(x / Tiles.CELL)
	var cy := floori(y / Tiles.CELL)
	if cx < 0 or cy < 0 or cx >= room.w or cy >= room.h:
		return -1000.0
	var i := cy * room.w + cx
	if room.tiles[i] == Tiles.GROUND or room.tiles[i] == Tiles.PATH:      # nearly always, and this is asked all the time
		return room.heights[i] * Tiles.BLOCK
	return Tiles.surface(room.height(cx, cy), room.tile(cx, cy), x / Tiles.CELL - cx, y / Tiles.CELL - cy)

func tile_at(x: float, y: float) -> int:
	return room.tile(floori(x / Tiles.CELL), floori(y / Tiles.CELL))

# ---------------------------------------------------------------- drawing
static func _hash(x: int, y: int) -> int:
	return absi((x * 374761393 + y * 668265263) ^ ((x * 31 + y * 17) << 7)) % 1009

func _slot(ci: CanvasItem, slot: int, at: Vector2, half: int = -1, animated: bool = false, level: int = 0) -> void:
	var src := Rect2((slot % SHEET_COLS) * SLOT, (slot / SHEET_COLS) * SLOT, SLOT, SLOT)
	var dst := Rect2(at, Vector2(SLOT, SLOT))
	if half >= 0:
		src.size.x = 16
		dst.size.x = 16
		src.position.x += half * 16
		dst.position.x += half * 16
	ci.draw_texture_rect_region(_tex, dst, src, Color(0.5 if animated else 1.0, (level + 4) / 64.0, 1))

func _draw_chunk(ci: CanvasItem, origin: Vector2i) -> void:
	var x0 := origin.x * CHUNK
	var y0 := origin.y * CHUNK
	for d in range(0, CHUNK * 2 - 1):
		for i in range(maxi(0, d - CHUNK + 1), mini(CHUNK, d + 1)):
			var x := x0 + i
			var y := y0 + d - i
			if room.inside(x, y):
				_draw_cell(ci, x, y)

## Lowest visible block level of the face touching a neighbour.
func _face_base(x: int, y: int) -> int:
	var t := room.tile(x, y)
	if t == Tiles.VOID:
		return -1 if _sea else -3
	return room.height(x, y) - (1 if Tiles.is_liquid(t) else 0)

func _draw_cell(ci: CanvasItem, x: int, y: int) -> void:
	var t := room.tile(x, y)
	var h := room.height(x, y)
	var at := Vector2((x - y) * 16 - 16, (x + y) * 8)
	if t == Tiles.VOID:
		if show_empty:
			_slot(ci, Slot.EMPTY, at + Vector2(0, -16))
		return
	var top := at - Vector2(0, h * 16)
	var v := _hash(x, y)
	# --- front faces
	for side in 2:
		var nx := x if side == 0 else x + 1
		var ny := y + 1 if side == 0 else y
		var base := _face_base(nx, ny)
		if Tiles.is_liquid(t):
			if base < h - 1:
				for k in range(h - base):
					_slot(ci, Slot.WATERFALL if t == Tiles.WATER else Slot.LAVAFALL, top + Vector2(0, 13 + k * 16), side, true, h - k)
			continue
		for k in range(h - base):
			_slot(ci, _face_slot(t, h - 1 - k, k, v + k * 7, x + y), top + Vector2(0, 8 + k * 16), side, false, h - k)
			if h - 1 - k == band:
				_slot(ci, Slot.WEED_BAND + ((x + y) & 1), top + Vector2(0, 8 + k * 16), side, false, LIT)
		if ledges:
			var g := _growth(x, y, nx, ny)
			if g != Growth.NONE:
				_slot(ci, (Slot.SALT_FACE if g == Growth.SALT else Slot.WEED_FACE) + ((x + y) & 1), top + Vector2(0, 8), side, false, LIT)
	# --- top
	top.y -= 16
	var ck := (x + y) & 1
	if Tiles.is_ramp(t):
		_slot(ci, Slot.RAMP + (t - Tiles.RAMP_N_LO) * 2 + ck, top, -1, false, h)
		return
	if Tiles.is_liquid(t):
		_slot(ci, Slot.WATER if t == Tiles.WATER else Slot.LAVA, top + Vector2(0, Tiles.LIQUID_DROP), -1, true, h)
		return
	if Tiles.is_belt(t):
		_slot(ci, Slot.BELT + (t - Tiles.BELT_N) * 4, top, -1, true, h)
	elif Tiles.is_dash(t):
		_slot(ci, Slot.DASH + t - Tiles.DASH_N, top, -1, false, h)
	else:
		match t:
			Tiles.PATH: _slot(ci, Slot.PATH + ck, top, -1, false, h)
			Tiles.ICE: _slot(ci, Slot.ICE + ck, top, -1, false, h)
			Tiles.MUD: _slot(ci, Slot.MUD + ck, top, -1, false, h)
			Tiles.CRUMBLE: _slot(ci, Slot.CRUMBLE + ck, top, -1, false, h)
			Tiles.SPIKES: _slot(ci, Slot.SPIKES, top, -1, false, h)
			_:
				_slot(ci, (Slot.TOP_A if ck == 0 else Slot.TOP_B) + v % 3, top, -1, false, h)
				if t == Tiles.RAIL:
					_slot(ci, Slot.RAIL + _rail_shape(x, y), top, -1, false, h)
				elif v % 23 == 0:
					_slot(ci, Slot.TUFT + v % 4, top, -1, false, h)
	# --- edges and contact shadows make height differences readable
	if _solid_above(x - 1, y, h):
		_slot(ci, Slot.SHADE_W, top, -1, false, h)
	elif _below(x - 1, y, h):
		_slot(ci, Slot.EDGE_W, top, -1, false, h)
	if _solid_above(x, y - 1, h):
		_slot(ci, Slot.SHADE_N, top, -1, false, h)
	elif _below(x, y - 1, h):
		_slot(ci, Slot.EDGE_N, top, -1, false, h)
	if _below(x, y + 1, h):
		_slot(ci, Slot.EDGE_S, top, -1, false, h)
	if _below(x + 1, y, h):
		_slot(ci, Slot.EDGE_E, top, -1, false, h)
	if ledges:
		for i in 4:
			var d: Vector2i = SIDES[i]
			var g := _growth(x, y, x + d.x, y + d.y)
			if g != Growth.NONE:
				_slot(ci, (Slot.SALT if g == Growth.SALT else Slot.WEED) + i, top, -1, false, LIT)

const SIDES: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0)]     # W, N, S, E like the slots
const LIT := 59                  ## a level so high that nothing shades it: salt and weed look the same everywhere
enum Growth { NONE, SALT, WEED }

## What grows on the rim of a cell on one side. It depends on the first ground out there that somebody
## can jump from, also across a gap.
func _growth(x: int, y: int, nx: int, ny: int) -> Growth:
	var t := room.tile(x, y)
	if t in [Tiles.VOID, Tiles.SPIKES] or Tiles.is_liquid(t) or Tiles.is_ramp(t):
		return Growth.NONE
	var n := Tiles.VOID
	for i in GAP + 1:
		n = room.tile(nx + (nx - x) * i, ny + (ny - y) * i)
		if n not in [Tiles.VOID, Tiles.LAVA, Tiles.SPIKES]:
			nx += (nx - x) * i
			ny += (ny - y) * i
			break
	if n in [Tiles.VOID, Tiles.LAVA, Tiles.SPIKES] or Tiles.is_ramp(n):
		return Growth.NONE
	var up := room.height(x, y) - room.height(nx, ny)
	if up <= 0:
		return Growth.NONE
	if up > REACH and up <= REACH_SERPENT:
		_tall[Vector2i(x / CHUNK, y / CHUNK)] = true
	var limit := mini(climb, REACH_SERPENT - 1) if n == Tiles.WATER else climb      # swimmers start lower
	return Growth.SALT if up <= limit else Growth.WEED

func _face_slot(t: int, level: int, from_top: int, v: int, parity: int) -> int:
	if level < 0:
		return Slot.FOAM if _sea else Slot.FADE + mini(-level - 1, 2)
	if t == Tiles.PATH:
		return Slot.PATH_CAP if from_top == 0 else Slot.PATH_MID
	if t == Tiles.ICE:
		return Slot.ICE_CAP if from_top == 0 else Slot.ICE_MID
	if from_top == 0:
		return Slot.CAP + (parity & 1)
	return Slot.MID + (2 if v % 11 == 0 else v % 2)

func _solid_above(x: int, y: int, h: int) -> bool:
	return room.tile(x, y) != Tiles.VOID and room.height(x, y) > h

func _below(x: int, y: int, h: int) -> bool:
	var t := room.tile(x, y)
	return t == Tiles.VOID or room.height(x, y) < h and not Tiles.is_ramp(t)

## 0 along x, 1 along y, 2..5 the four corners.
func _rail_shape(x: int, y: int) -> int:
	var e := room.tile(x + 1, y) == Tiles.RAIL
	var w := room.tile(x - 1, y) == Tiles.RAIL
	var s := room.tile(x, y + 1) == Tiles.RAIL
	var n := room.tile(x, y - 1) == Tiles.RAIL
	if e and w: return 0
	if n and s: return 1
	if e and s: return 2
	if e and n: return 3
	if w and s: return 4
	if w and n: return 5
	return 1 if n or s else 0
